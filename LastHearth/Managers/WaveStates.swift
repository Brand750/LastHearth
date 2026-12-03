//
//  WaveStates.swift
//  LastHearth
//
//  Created by on 09/09/26.
//

import GameplayKit

/// These states deliberately do almost nothing themselves — each just
/// forwards to a method on WaveManager and declares which states are
/// legal to move to next. Keeping the actual behavior centralized in
/// WaveManager (rather than spread across five files) keeps the logic
/// easy to read in one place; GKStateMachine is being used here mainly
/// for the transition-validity guarantees, not to scatter code.

final class WaveWaitingState: GKState {
    unowned let manager: WaveManager
    init(manager: WaveManager) { self.manager = manager }
    override func didEnter(from previousState: GKState?) { manager.handleWaitingState() }
    override func isValidNextState(_ stateClass: AnyClass) -> Bool {
        stateClass == WaveSpawningState.self
    }
}

final class WaveSpawningState: GKState {
    unowned let manager: WaveManager
    init(manager: WaveManager) { self.manager = manager }
    override func didEnter(from previousState: GKState?) { manager.handleSpawningState() }
    override func isValidNextState(_ stateClass: AnyClass) -> Bool {
        stateClass == WaveActiveState.self
    }
}

final class WaveActiveState: GKState {
    unowned let manager: WaveManager
    init(manager: WaveManager) { self.manager = manager }
    override func didEnter(from previousState: GKState?) { manager.handleActiveState() }
    override func isValidNextState(_ stateClass: AnyClass) -> Bool {
        stateClass == WaveClearedState.self
    }
}

final class WaveClearedState: GKState {
    unowned let manager: WaveManager
    init(manager: WaveManager) { self.manager = manager }
    override func didEnter(from previousState: GKState?) { manager.handleClearedState() }
    override func isValidNextState(_ stateClass: AnyClass) -> Bool {
        stateClass == WaveWaitingState.self || stateClass == AllWavesClearedState.self
    }
}

final class AllWavesClearedState: GKState {
    unowned let manager: WaveManager
    init(manager: WaveManager) { self.manager = manager }
    override func didEnter(from previousState: GKState?) { manager.handleAllWavesCleared() }
    override func isValidNextState(_ stateClass: AnyClass) -> Bool { false }
}
