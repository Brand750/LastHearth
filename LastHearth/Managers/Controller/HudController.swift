//
//  HudController.swift
//  LastHearth
//
//  Created by on 08/09/26.
//

import SpriteKit

/// Owns the top HUD row. It reads three label nodes positioned in the Scene
/// Editor (`scoreLabel`, `waveLabel`, `ammoLabel`) but owns all of their
/// styling in code, because trusting editor-authored specifics here is what
/// made the HUD unreadable in the first place.
///
/// Each readout is a caption plus a value, and the split matters: the .sks
/// labels were authored with their captions as their *text* ("SCORE",
/// "WAVE", "AMMO"), so the first `updateScore(0)` overwrote the word SCORE
/// with a bare `0` and the player lost any idea what the number meant. AMMO
/// only appeared to survive because nothing wrote to that label until the
/// first reload. Captions are now separate nodes that nothing ever writes to,
/// and the .sks labels are used purely as value fields — and as the source of
/// truth for where each column sits horizontally.
final class HUDController {

    private weak var scoreValue: SKLabelNode?
    private weak var waveValue: SKLabelNode?
    private weak var ammoValue: SKLabelNode?
    private weak var hudContainer: SKNode?

    private var ammoPips: [SKSpriteNode] = []
    private var reloadRing: SKShapeNode?

    /// Vertical layout inside `hudContainer`, which sits at the top of the
    /// scene and is backed by a 2532 × 150 bar — so everything here has to
    /// stay within roughly ±75 of the container's origin to remain on that
    /// bar and keep its contrast.
    private enum Row {
        static let caption: CGFloat = 34
        static let value: CGFloat = -14
        static let pips: CGFloat = -58
    }

    init?(hudContainer: SKNode) {
        guard
            let score = hudContainer.childNode(withName: "scoreLabel") as? SKLabelNode,
            let wave = hudContainer.childNode(withName: "waveLabel") as? SKLabelNode,
            let ammo = hudContainer.childNode(withName: "ammoLabel") as? SKLabelNode
        else {
            print("⚠️ HUDController: one or more labels missing under hudContainer.")
            return nil
        }
        self.hudContainer = hudContainer
        self.scoreValue = score
        self.waveValue = wave
        self.ammoValue = ammo

        darkenExistingBackdrop()
        buildColumns()
    }

    /// The .sks already contains a full-width bar sprite behind the row, so
    /// this darkens that one rather than adding a second backdrop on top of
    /// it (which is what an earlier pass did — two stacked scrims, one of
    /// them sized from guessed padding). Identified by width because the node
    /// is unnamed in the editor.
    private func darkenExistingBackdrop() {
        guard let hudContainer else { return }

        let sprites = hudContainer.children.compactMap { $0 as? SKSpriteNode }
        guard let bar = sprites.max(by: { $0.size.width < $1.size.width }) else {
            // No authored bar — fall back to making one, so the HUD is never
            // left as bare text over the battlefield art.
            let fallback = SKShapeNode(rectOf: CGSize(width: 2532, height: 150))
            fallback.fillColor = Theme.scrim(alpha: 0.72)
            fallback.strokeColor = .clear
            fallback.zPosition = -1
            hudContainer.insertChild(fallback, at: 0)
            return
        }

        bar.color = Theme.scrim(alpha: 1.0)
        bar.colorBlendFactor = 1.0
        bar.alpha = 0.72
        bar.zPosition = -1
    }

    /// Builds a caption above each value label, in place, using each .sks
    /// label's own x position — so the three columns stay wherever they were
    /// arranged in the editor.
    private func buildColumns() {
        style(scoreValue, caption: "SCORE")
        style(waveValue, caption: "WAVE")
        style(ammoValue, caption: "AMMO")
    }

    private func style(_ value: SKLabelNode?, caption: String) {
        guard let value, let hudContainer else { return }

        value.fontName = Theme.fontBold
        value.fontSize = 50
        value.fontColor = Theme.textPrimary
        value.horizontalAlignmentMode = .center
        value.verticalAlignmentMode = .center
        value.text = "—"
        value.position = CGPoint(x: value.position.x, y: Row.value)
        value.zPosition = 10

        let captionLabel = SKLabelNode(text: caption)
        captionLabel.fontName = Theme.fontBold
        captionLabel.fontSize = 28
        captionLabel.fontColor = Theme.accent
        captionLabel.horizontalAlignmentMode = .center
        captionLabel.verticalAlignmentMode = .center
        captionLabel.position = CGPoint(x: value.position.x, y: Row.caption)
        captionLabel.zPosition = 10
        hudContainer.addChild(captionLabel)
    }

    // MARK: - Ammo

    func setupAmmoPips(magSize: Int) {
        guard let ammoValue, let hudContainer else { return }
        ammoPips.forEach { $0.removeFromParent() }
        ammoPips.removeAll()

        let pipSize = CGSize(width: 16, height: 8)
        let spacing: CGFloat = 24
        let startX = ammoValue.position.x - CGFloat(magSize - 1) * spacing / 2

        for i in 0..<magSize {
            let pip = SKSpriteNode(color: Theme.textPrimary, size: pipSize)
            pip.position = CGPoint(x: startX + CGFloat(i) * spacing, y: Row.pips)
            pip.zPosition = 10
            hudContainer.addChild(pip)
            ammoPips.append(pip)
        }
        updateAmmo(current: magSize, max: magSize)
    }

    func updateAmmo(current: Int, max: Int) {
        ammoValue?.text = "\(current)/\(max)"
        ammoValue?.fontColor = current == 0 ? Theme.danger : Theme.textPrimary

        for (index, pip) in ammoPips.enumerated() {
            // Spent rounds stay visible as dim slots rather than vanishing, so
            // magazine size reads at a glance even when nearly empty. Dimming
            // by alpha alone keeps one colour in play instead of introducing a
            // grey that fights the palette.
            pip.alpha = index < current ? 1.0 : 0.22
        }
    }

    /// Replaces the ammo readout with a ring that fills over exactly the
    /// weapon's reload duration. The ring uses `Theme.reticle` — the same
    /// colour as the cursor — so "the weapon is busy" and "the weapon is
    /// pointed here" read as one system.
    func beginReload(duration: TimeInterval) {
        guard let ammoValue, let hudContainer else { return }

        ammoValue.text = "RELOADING"
        ammoValue.fontSize = 34
        ammoValue.fontColor = Theme.reticle

        ammoPips.forEach { $0.alpha = 0.12 }

        let radius: CGFloat = 16
        let ring = SKShapeNode()
        ring.strokeColor = Theme.reticle
        ring.lineWidth = 5
        ring.fillColor = .clear
        ring.position = CGPoint(x: ammoValue.position.x, y: Row.pips)
        ring.zPosition = 11
        hudContainer.addChild(ring)
        reloadRing = ring

        let sweep = SKAction.customAction(withDuration: duration) { node, elapsed in
            guard let shape = node as? SKShapeNode else { return }
            let progress = min(elapsed / CGFloat(duration), 1)
            let path = CGMutablePath()
            path.addArc(center: .zero, radius: radius,
                        startAngle: .pi / 2,
                        endAngle: .pi / 2 - progress * 2 * .pi,
                        clockwise: true)
            shape.path = path
        }
        ring.run(sweep)
    }

    func endReload() {
        ammoValue?.fontSize = 50
        ammoValue?.fontColor = Theme.textPrimary
        reloadRing?.removeFromParent()
        reloadRing = nil
    }

    // MARK: - Readouts

    func updateScore(_ value: Int) {
        scoreValue?.text = "\(value)"
    }

    func updateWave(_ value: Int, of total: Int) {
        waveValue?.text = "\(value)/\(total)"
    }
}
