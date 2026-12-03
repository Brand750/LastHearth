//
//  AimController.swift
//  LastHearth
//
//  Created on 08/09/26.
//

import SpriteKit

/// Owns the reticle visual and turns raw touch points into a clamped aim
/// position inside the playable area. Visual language matches the design
/// reference: a dashed circle + crosshair in the game's accent color, with
/// a dashed aim line that only appears while actively dragging. The
/// reticle itself stays constant brightness whether idle or active — only
/// the line toggles — matching what the reference footage actually does.
final class AimController {

    private(set) var currentAimPoint: CGPoint
    let muzzleOrigin: CGPoint

    private let playableBounds: CGRect
    private let reticleNode: SKNode
    private var aimLineNode: SKShapeNode?
    private weak var scene: SKScene?

    init(scene: SKScene, muzzleOrigin: CGPoint, playableBounds: CGRect) {
        self.scene = scene
        self.muzzleOrigin = muzzleOrigin
        self.playableBounds = playableBounds
        self.currentAimPoint = CGPoint(x: playableBounds.midX, y: playableBounds.midY)
        self.reticleNode = Self.buildReticleNode()

        reticleNode.position = currentAimPoint
        reticleNode.zPosition = 50
        scene.addChild(reticleNode)
    }

    /// Call from touchesBegan/Moved. `active` controls only whether the
    /// dashed aim line is drawn — the reticle's own look doesn't change.
    func updateAim(to touchPoint: CGPoint, active: Bool) {
        var target = touchPoint
        target.y += 90 // lift above the finger so the reticle isn't hidden

        currentAimPoint = CGPoint(
            x: min(playableBounds.maxX, max(playableBounds.minX, target.x)),
            y: min(playableBounds.maxY, max(playableBounds.minY, target.y))
        )

        reticleNode.position = currentAimPoint
        setActive(active)
    }

    func setActive(_ active: Bool) {
        updateAimLine(visible: active)
    }

    /// A small visual "punch" on the reticle when firing, standing in for
    /// gun recoil until there's an actual gun sprite worth kicking.
    func punch() {
        reticleNode.run(.sequence([
            .scale(to: 1.15, duration: 0.03),
            .scale(to: 1.0, duration: 0.08)
        ]))
    }

    private func updateAimLine(visible: Bool) {
        guard visible else {
            aimLineNode?.removeFromParent()
            aimLineNode = nil
            return
        }
        if aimLineNode == nil {
            let line = SKShapeNode()
            line.strokeColor = Theme.reticle
            line.lineWidth = 2
            line.alpha = 0.6
            line.zPosition = 40
            scene?.addChild(line)
            aimLineNode = line
        }
        aimLineNode?.path = Self.dashedPath(from: muzzleOrigin, to: currentAimPoint)
    }

    private static func buildReticleNode() -> SKNode {
        let container = SKNode()
        container.name = "reticleNode"
        let radius: CGFloat = 48

        // Theme.reticle rather than Theme.accent: the cursor is the one
        // element that has to stay findable while it travels over every part
        // of the background, so it uses the brighter, higher-luminance gold.
        // Shape is unchanged.
        let circle = SKShapeNode(path: dashedCircle(radius: radius))
        circle.strokeColor = Theme.reticle
        circle.lineWidth = 2
        circle.fillColor = .clear
        container.addChild(circle)

        let crossLength: CGFloat = 24
        let hLine = SKShapeNode(rectOf: CGSize(width: crossLength, height: 2))
        hLine.fillColor = Theme.reticle
        hLine.strokeColor = .clear
        container.addChild(hLine)

        let vLine = SKShapeNode(rectOf: CGSize(width: 2, height: crossLength))
        vLine.fillColor = Theme.reticle
        vLine.strokeColor = .clear
        container.addChild(vLine)

        return container
    }

    /// Turns a plain circle path into a dashed one — this is what gives
    /// the reticle its "targeting" look instead of a solid ring.
    private static func dashedCircle(radius: CGFloat, pattern: [CGFloat] = [4, 3]) -> CGPath {
        let path = CGMutablePath()
        path.addArc(center: .zero, radius: radius, startAngle: 0, endAngle: .pi * 2, clockwise: true)
        return path.copy(dashingWithPhase: 0, lengths: pattern)
    }

    private static func dashedPath(from start: CGPoint, to end: CGPoint, pattern: [CGFloat] = [8, 6]) -> CGPath {
        let path = CGMutablePath()
        path.move(to: start)
        path.addLine(to: end)
        return path.copy(dashingWithPhase: 0, lengths: pattern)
    }
}
