//
//  PerfectShotController.swift
//  LastHearth
//
//  Created by on 09/09/26.
//

import SpriteKit
import UIKit

/// The design doc's WONDER pillar: land a shot dead-centre on an enemy and
/// the world briefly drops into slow motion while the camera pushes in.
/// This is the one moment in the game that exists purely to feel good, so
/// it's its own controller rather than another branch inside
/// EffectsController (which handles instantaneous feedback — tracers,
/// sparks, shake — none of which alter game time).
///
/// Deliberately does NOT touch `scene.speed`. Scaling the scene's speed
/// would also slow the SKActions used to *undo* the slow motion, which
/// means the restore timer has to be pre-divided by the slow factor to
/// come out right — a genuinely confusing bit of arithmetic to leave in the
/// codebase. Instead the slow factor is published through
/// `onTimeScaleChanged` and GameScene applies it to the things that
/// actually represent gameplay time (enemy agents and their animations),
/// leaving this controller's own sequencing running in real time.
final class PerfectShotController: SKNode {

    /// How slow gameplay runs during the moment. Low enough to be obvious,
    /// high enough that the player isn't just waiting.
    let slowFactor: CGFloat = 0.25

    /// Real-time length of the whole moment. Kept short on purpose: this
    /// fires on every perfect hit, and anything longer starts to feel like
    /// a penalty for aiming well rather than a reward.
    let duration: TimeInterval = 0.45

    /// Camera push-in. Subtle — a big zoom on a fixed single-screen
    /// battlefield crops away the enemies the player still needs to see.
    let zoomScale: CGFloat = 0.9

    private weak var camera: SKCameraNode?
    private let cameraRestScale: CGFloat
    private let haptic = UIImpactFeedbackGenerator(style: .heavy)

    /// Guards against re-entry. Two perfect hits in quick succession would
    /// otherwise nest their restore timers and leave gameplay stuck slow.
    private(set) var isActive = false

    /// 1.0 means normal speed; `slowFactor` means slowed. GameScene owns
    /// what "time" actually means for enemies, so it applies this.
    var onTimeScaleChanged: ((CGFloat) -> Void)?

    private enum ActionKey {
        static let zoom = "perfectZoom"
        static let restore = "perfectRestore"
    }

    init(camera: SKCameraNode?) {
        self.camera = camera
        self.cameraRestScale = camera?.xScale ?? 1.0
        super.init()
        haptic.prepare()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) not used — PerfectShotController is created in code.")
    }

    func trigger() {
        guard !isActive else { return }
        isActive = true

        haptic.impactOccurred()
        onTimeScaleChanged?(slowFactor)
        pushCameraIn()

        run(.sequence([
            .wait(forDuration: duration),
            .run { [weak self] in self?.end() }
        ]), withKey: ActionKey.restore)
    }

    private func end() {
        onTimeScaleChanged?(1.0)
        isActive = false
        haptic.prepare()
    }

    /// Snaps in fast and eases back out over the rest of the moment, which
    /// is what makes it read as an impact rather than a camera move.
    private func pushCameraIn() {
        guard let camera else { return }

        let zoomIn = SKAction.scale(to: cameraRestScale * zoomScale, duration: 0.06)
        zoomIn.timingMode = .easeOut
        let zoomOut = SKAction.scale(to: cameraRestScale, duration: duration - 0.06)
        zoomOut.timingMode = .easeInEaseOut

        camera.removeAction(forKey: ActionKey.zoom)
        camera.run(.sequence([zoomIn, zoomOut]), withKey: ActionKey.zoom)
    }

    /// Called when a run ends mid-moment, so a lingering slow factor can't
    /// leak into the results screen or the next run.
    func cancel() {
        guard isActive else { return }
        removeAction(forKey: ActionKey.restore)
        camera?.removeAction(forKey: ActionKey.zoom)
        camera?.setScale(cameraRestScale)
        end()
    }
}
