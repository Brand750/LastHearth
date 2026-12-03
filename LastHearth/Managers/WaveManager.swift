//
//  WaveManager.swift
//  LastHearth
//
//  Created by on 09/09/26.
//

import SpriteKit
import GameplayKit

/// Owns wave timing and composition only — it has no idea what an
/// SKScene or EnemyNode is. It reports "spawn this type now" through a
/// callback and lets GameScene handle the actual node creation, the same
/// seam pattern WeaponController uses for firing. Subclassing SKNode (and
/// being added as an invisible child) lets it use run(SKAction.wait...)
/// for spawn/wave timing instead of manual per-frame countdowns.
final class WaveManager: SKNode {

    private let waveDefinitions: [WaveDefinition]
    private var currentWaveIndex = 0
    private var spawnQueue: [EnemyType] = []
    private var activeEnemyCount = 0

    /// Set once the run has ended (house destroyed). Every timed step
    /// checks it, because SKActions already queued when the house falls
    /// would otherwise keep spawning into a finished game.
    private var isStopped = false

    var onSpawnRequest: ((EnemyType) -> Void)?
    var onWaveChanged: ((_ current: Int, _ total: Int) -> Void)?
    var onAllWavesCleared: (() -> Void)?

    /// 1-based, for display and for the results screen. Clamped because
    /// the index runs one past the end after the final wave clears.
    var currentWaveNumber: Int {
        min(currentWaveIndex + 1, waveDefinitions.count)
    }

    var totalWaves: Int { waveDefinitions.count }

    private lazy var stateMachine = GKStateMachine(states: [
        WaveWaitingState(manager: self),
        WaveSpawningState(manager: self),
        WaveActiveState(manager: self),
        WaveClearedState(manager: self),
        AllWavesClearedState(manager: self)
    ])

    init(waveDefinitions: [WaveDefinition] = WaveDefinition.all) {
        self.waveDefinitions = waveDefinitions
        super.init()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) not used — WaveManager is created in code.")
    }

    func start() {
        stateMachine.enter(WaveWaitingState.self)
    }

    /// Halts wave progression permanently — used when the house falls
    /// mid-wave. Cancelling the queued SKActions is the whole job; there's
    /// no timer state to unwind because none of the pacing was ever
    /// hand-rolled in an update loop.
    func stop() {
        isStopped = true
        removeAllActions()
        spawnQueue.removeAll()
    }

    /// GameScene calls this whenever an enemy leaves the field — for now
    /// that only means "reached the house" (a placeholder distance check);
    /// once Phase 5 adds real hit detection, "killed by the player" will
    /// call this too. WaveManager doesn't need to know the difference.
    func enemyDidLeaveField() {
        guard !isStopped else { return }
        activeEnemyCount -= 1
        if activeEnemyCount <= 0 && spawnQueue.isEmpty {
            stateMachine.enter(WaveClearedState.self)
        }
    }

    // MARK: - State behavior (called by WaveStates.swift)

    func handleWaitingState() {
        guard !isStopped else { return }
        let wave = waveDefinitions[currentWaveIndex]
        onWaveChanged?(currentWaveIndex + 1, waveDefinitions.count)

        run(.sequence([
            .wait(forDuration: wave.delayBeforeStart),
            .run { [weak self] in self?.stateMachine.enter(WaveSpawningState.self) }
        ]))
    }

    func handleSpawningState() {
        guard !isStopped else { return }
        let wave = waveDefinitions[currentWaveIndex]
        spawnQueue = wave.enemyCounts.flatMap { type, count in
            Array(repeating: type, count: count)
        }.shuffled()
        activeEnemyCount = spawnQueue.count
        let totalToSpawn = spawnQueue.count

        let spawnOne = SKAction.run { [weak self] in
            guard let self, !self.spawnQueue.isEmpty else { return }
            let next = self.spawnQueue.removeFirst()
            self.onSpawnRequest?(next)
        }
        let step = SKAction.sequence([spawnOne, .wait(forDuration: wave.spawnInterval)])

        run(.sequence([
            .repeat(step, count: max(totalToSpawn, 1)),
            .run { [weak self] in self?.stateMachine.enter(WaveActiveState.self) }
        ]))
    }

    func handleActiveState() {
        // Covers the edge case of an empty wave definition — nothing to
        // wait for, so clear immediately instead of waiting forever.
        if activeEnemyCount <= 0 {
            stateMachine.enter(WaveClearedState.self)
        }
    }

    func handleClearedState() {
        guard !isStopped else { return }
        currentWaveIndex += 1
        if currentWaveIndex >= waveDefinitions.count {
            stateMachine.enter(AllWavesClearedState.self)
        } else {
            run(.sequence([
                .wait(forDuration: 1.0),
                .run { [weak self] in self?.stateMachine.enter(WaveWaitingState.self) }
            ]))
        }
    }

    func handleAllWavesCleared() {
        onAllWavesCleared?()
    }
}
