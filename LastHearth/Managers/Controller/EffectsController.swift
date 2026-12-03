//
//  EffectsController.swift
//  LastHearth
//
//  Created by on 08/09/26.
//

import SpriteKit

/// All short-lived visual feedback lives here: tracers, impact sparks,
/// muzzle flash, and camera shake. Every effect follows the same pattern —
/// create a node, run an SKAction that animates and removes it — so
/// nothing here needs a per-frame update loop; SpriteKit's action system
/// owns the timing. Colors come from Theme so this stays visually
/// consistent with the reticle and aim line.
final class EffectsController {

    private weak var scene: SKScene?
    private weak var camera: SKCameraNode?
    private let cameraRestPosition: CGPoint

    init(scene: SKScene, camera: SKCameraNode) {
        self.scene = scene
        self.camera = camera
        self.cameraRestPosition = camera.position
    }

    func fireTracer(from start: CGPoint, to end: CGPoint) {
        guard let scene else { return }
        let path = CGMutablePath()
        path.move(to: start)
        path.addLine(to: end)

        let line = SKShapeNode(path: path)
        line.strokeColor = Theme.tracer
        line.lineWidth = 3
        line.zPosition = 60
        scene.addChild(line)

        line.run(.sequence([
            .fadeAlpha(to: 0, duration: 0.17),
            .removeFromParent()
        ]))
    }

    func spawnSparks(at point: CGPoint, count: Int = 7) {
        guard let scene else { return }
        for _ in 0..<count {
            let angle = CGFloat.random(in: 0...(.pi * 2))
            let speed = CGFloat.random(in: 50...200)
            let life = TimeInterval.random(in: 0.15...0.30)

            let spark = SKShapeNode(circleOfRadius: CGFloat.random(in: 1...3))
            spark.fillColor = Theme.accent
            spark.strokeColor = .clear
            spark.position = point
            spark.zPosition = 55
            scene.addChild(spark)

            let displacement = CGVector(dx: cos(angle) * speed * CGFloat(life),
                                         dy: sin(angle) * speed * CGFloat(life))
            spark.run(.sequence([
                .group([
                    .move(by: displacement, duration: life),
                    .fadeOut(withDuration: life)
                ]),
                .removeFromParent()
            ]))
        }
    }

    func showMuzzleFlash(at point: CGPoint) {
        guard let scene else { return }
        let flash = SKShapeNode(circleOfRadius: 10)
        flash.fillColor = Theme.tracer
        flash.strokeColor = .clear
        flash.alpha = 0.9
        flash.position = point
        flash.zPosition = 65
        scene.addChild(flash)

        flash.run(.sequence([
            .group([.scale(to: 1.6, duration: 0.06), .fadeOut(withDuration: 0.08)]),
            .removeFromParent()
        ]))
    }

    /// The visual half of a perfect shot. PerfectShotController handles the
    /// time/camera/haptic side; this is just the burst at the impact point,
    /// which belongs here with the rest of the one-shot particle work.
    /// An expanding ring plus a heavier spark count is enough to make the
    /// hit read as special without a whole new effect vocabulary.
    func spawnPerfectBurst(at point: CGPoint) {
        guard let scene else { return }

        let ring = SKShapeNode(circleOfRadius: 18)
        ring.strokeColor = Theme.tracer
        ring.lineWidth = 4
        ring.fillColor = .clear
        ring.position = point
        ring.zPosition = 66
        scene.addChild(ring)

        let expand = SKAction.scale(to: 3.4, duration: 0.28)
        expand.timingMode = .easeOut
        ring.run(.sequence([
            .group([expand, .fadeOut(withDuration: 0.28)]),
            .removeFromParent()
        ]))

        let flash = SKShapeNode(circleOfRadius: 26)
        flash.fillColor = Theme.tracer
        flash.strokeColor = .clear
        flash.alpha = 0.85
        flash.position = point
        flash.zPosition = 67
        scene.addChild(flash)
        flash.run(.sequence([
            .group([.scale(to: 0.2, duration: 0.14), .fadeOut(withDuration: 0.14)]),
            .removeFromParent()
        ]))

        spawnSparks(at: point, count: 20)
    }

    func triggerScreenShake(magnitude: CGFloat = 6) {
        guard let camera else { return }
        var jitters: [SKAction] = []
        for _ in 0..<5 {
            let dx = CGFloat.random(in: -magnitude...magnitude)
            let dy = CGFloat.random(in: -magnitude...magnitude)
            let point = CGPoint(x: cameraRestPosition.x + dx, y: cameraRestPosition.y + dy)
            jitters.append(.move(to: point, duration: 0.02))
        }
        jitters.append(.move(to: cameraRestPosition, duration: 0.03))
        camera.run(.sequence(jitters))
    }
}
