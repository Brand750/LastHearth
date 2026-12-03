//
//  EnemyNode.swift
//  LastHearth
//
//  Created by on 08/09/26.
//

import SpriteKit
import GameplayKit

/// A single enemy. Health and animation are plain properties — no
/// GameplayKit needed for those. Movement is fully delegated to a
/// GKAgent2D, because "walk toward a target within speed/acceleration
/// limits" is exactly what GameplayKit's steering system solves; there's
/// no reason to hand-write that math.
///
/// Animation is driven entirely by SKAction sequences keyed by name, so
/// there's no per-frame animation bookkeeping here either — the only
/// reason this node needs a frame tick at all is `agent.update(deltaTime:)`,
/// which GameScene owns.
final class EnemyNode: SKSpriteNode {

    /// Which animation currently owns the sprite. This is a plain enum
    /// rather than a GKStateMachine on purpose: there are four states, the
    /// transitions are trivial, and every transition is just "swap the
    /// running SKAction". GKStateMachine earns its place in WaveManager
    /// because wave order matters; here it would be ceremony.
    enum AnimationState {
        case walking, flinching, attacking, dying
    }

    let type: EnemyType
    private(set) var health: CGFloat
    private(set) var state: AnimationState = .walking
    let agent = GKAgent2D()

    /// True until the death or attack animation has been started. GameScene
    /// uses this to make sure an enemy already resolving its final animation
    /// can't be shot again, counted twice, or reach the house twice.
    var isResolving: Bool { state == .dying || state == .attacking }

    private var walkTextures: [SKTexture] = []
    private var hitTextures: [SKTexture] = []
    private var deathTextures: [SKTexture] = []
    private var attackTextures: [SKTexture] = []

    private enum ActionKey {
        static let walk = "walk"
        static let flinch = "flinch"
        static let attack = "attack"
        static let death = "death"
        static let tint = "tint"
    }

    /// Takes the spawn position directly instead of leaving the caller to
    /// set `.position` afterward — the node and the agent are configured
    /// from the same value in the same step, so there's never a frame
    /// where they disagree about where the enemy actually is.
    init(type: EnemyType, spawnPosition: CGPoint) {
        self.type = type
        self.health = type.maxHealth

        let atlas = SKTextureAtlas(named: type.atlasName)
        let firstTexture = atlas.textureNamed("\(type.walkFramePrefix)1")

        super.init(texture: firstTexture, color: .clear, size: type.frameSize)

        position = spawnPosition
        walkTextures = Self.frames(from: atlas, prefix: type.walkFramePrefix, count: type.walkFrameCount)
        hitTextures = Self.frames(from: atlas, prefix: type.hitFramePrefix, count: type.hitFrameCount)
        deathTextures = Self.frames(from: atlas, prefix: type.deathFramePrefix, count: type.deathFrameCount)
        attackTextures = Self.frames(from: atlas, prefix: type.attackFramePrefix, count: type.attackFrameCount)

        configureAgent(at: spawnPosition)
        startWalking()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) not used — EnemyNode is always created in code, never placed in the Scene Editor.")
    }

    private static func frames(from atlas: SKTextureAtlas, prefix: String, count: Int) -> [SKTexture] {
        (1...count).map { atlas.textureNamed("\(prefix)\($0)") }
    }

    private func configureAgent(at spawnPosition: CGPoint) {
        agent.position = vector_float2(Float(spawnPosition.x), Float(spawnPosition.y))
        agent.maxSpeed = Float(type.moveSpeed)
        agent.maxAcceleration = Float(type.moveSpeed * 2)
        agent.radius = Float(max(size.width, size.height) / 2)
        agent.delegate = self
    }

    func beginSeeking(_ targetAgent: GKAgent2D) {
        let seek = GKGoal(toSeekAgent: targetAgent)
        agent.behavior = GKBehavior(goal: seek, weight: 1.0)
    }

    /// Cuts all steering so the creature stands still for its final
    /// animation. In practice GameScene also stops calling
    /// `agent.update(deltaTime:)` on a retired enemy, so this is belt and
    /// braces — but it means an EnemyNode is safe to leave in an update
    /// loop after it starts dying instead of relying on the caller to
    /// remember. `velocity` is read-only on GKAgent2D, hence zeroing the
    /// limits rather than the vector.
    private func stopSteering() {
        agent.behavior = nil
        agent.maxSpeed = 0
        agent.maxAcceleration = 0
    }

    // MARK: - Damage

    /// Applies damage and, if the enemy survives it, plays the flinch.
    /// Death is NOT triggered from here: GameScene decides when to kill an
    /// enemy so it can also award score, notify the wave manager, and keep
    /// its own active-enemy list straight in one place.
    func takeDamage(_ amount: CGFloat) {
        guard !isResolving else { return }
        health -= amount
        if health > 0 {
            playHitFlinch()
        }
    }

    // MARK: - Animations

    private func startWalking() {
        state = .walking
        let animation = SKAction.animate(with: walkTextures, timePerFrame: type.walkFrameDuration)
        run(.repeatForever(animation), withKey: ActionKey.walk)
    }

    /// Briefly interrupts the walk cycle with the creature's two hit
    /// frames, then resumes walking. Steering is left running — the enemy
    /// keeps advancing through the flinch, which reads better than a
    /// full stop and keeps the pressure on the player.
    private func playHitFlinch() {
        guard state == .walking || state == .flinching else { return }

        removeAction(forKey: ActionKey.walk)
        removeAction(forKey: ActionKey.flinch)
        state = .flinching

        let flash = SKAction.sequence([
            .colorize(with: .white, colorBlendFactor: 0.75, duration: 0.02),
            .colorize(withColorBlendFactor: 0, duration: 0.12)
        ])
        run(flash, withKey: ActionKey.tint)

        let flinch = SKAction.animate(with: hitTextures, timePerFrame: type.hitFrameDuration)
        run(.sequence([
            flinch,
            .run { [weak self] in self?.startWalking() }
        ]), withKey: ActionKey.flinch)
    }

    /// Plays the death frames, then fades out and calls back so the caller
    /// can remove the node. The node deliberately stays in the scene for
    /// the duration — GameScene drops it from its active list immediately,
    /// so a corpse mid-animation is untargetable and already counted.
    func playDeath(completion: @escaping () -> Void) {
        guard state != .dying else { return }
        state = .dying
        stopSteering()

        removeAllActions()
        colorBlendFactor = 0
        zPosition -= 1 // corpses settle under anything still walking

        let death = SKAction.animate(with: deathTextures, timePerFrame: type.deathFrameDuration)
        run(.sequence([
            death,
            .fadeOut(withDuration: 0.25),
            .run(completion)
        ]), withKey: ActionKey.death)
    }

    /// Plays the attack frames and calls back at the moment the swing
    /// should land, partway through, rather than after the whole
    /// animation — the hit needs to connect on contact, not on recovery.
    func playAttack(damageFrame: Double = 0.5, onDamage: @escaping () -> Void, completion: @escaping () -> Void) {
        guard !isResolving else { return }
        state = .attacking
        stopSteering()

        removeAllActions()
        colorBlendFactor = 0

        let total = type.attackFrameDuration * Double(type.attackFrameCount)
        let impactDelay = total * min(max(damageFrame, 0), 1)

        let attack = SKAction.animate(with: attackTextures, timePerFrame: type.attackFrameDuration)
        run(.sequence([attack, .run(completion)]), withKey: ActionKey.attack)

        // Runs alongside the animation instead of being spliced into it, so
        // the impact timing can be tuned without rebuilding the frame list.
        run(.sequence([.wait(forDuration: impactDelay), .run(onDamage)]))
    }
}

extension EnemyNode: GKAgentDelegate {
    func agentDidUpdate(_ agent: GKAgent) {
        guard let agent2D = agent as? GKAgent2D else { return }
        position = CGPoint(x: CGFloat(agent2D.position.x), y: CGFloat(agent2D.position.y))

        if agent2D.velocity.x != 0 {
            xScale = agent2D.velocity.x < 0 ? -abs(xScale) : abs(xScale)
        }
    }
}
