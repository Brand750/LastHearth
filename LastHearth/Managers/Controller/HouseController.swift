//
//  HouseController.swift
//  LastHearth
//
//  Created by on 09/09/26.
//

import SpriteKit

/// Owns the one number the whole run is really about: how much house is
/// left, and the bar that shows it.
///
/// The bar lives directly beneath the house rather than up in the HUD. Two
/// reasons: it removes the need to label it at all (a bar under the house is
/// self-evidently the house's health, where a bar in the HUD needed a "HOUSE"
/// caption *and* a numeric readout to explain itself), and it puts the
/// feedback where the player is already looking when something reaches the
/// house. It's attached as a child of the house sprite, so it tracks the house
/// automatically instead of duplicating its position as a constant.
final class HouseController {

    let maxHP: CGFloat
    private(set) var currentHP: CGFloat

    /// Once the house is down, further hits are ignored. Several enemies
    /// can land attacks in the same frame, and without this the game-over
    /// callback would fire more than once.
    private(set) var isDestroyed = false

    private weak var houseNode: SKSpriteNode?
    private var barFill: SKSpriteNode?
    private var barValue: SKLabelNode?
    private var barSize = CGSize(width: 420, height: 26)

    /// No `onHPChanged` seam any more: the bar is this type's own child, so
    /// nothing outside needs to hear about every HP change. `onDamaged` stays
    /// because the screen shake belongs to EffectsController, and `onDestroyed`
    /// because ending the run belongs to GameScene.
    var onDamaged: ((_ amount: CGFloat) -> Void)?
    var onDestroyed: (() -> Void)?

    init(houseNode: SKSpriteNode?, maxHP: CGFloat = 100) {
        self.houseNode = houseNode
        self.maxHP = maxHP
        self.currentHP = maxHP
    }

    var hpFraction: CGFloat { maxHP > 0 ? currentHP / maxHP : 0 }

    // MARK: - Bar

    /// Builds the bar under the house. Placement is derived from the sprite's
    /// own size and anchor point rather than `.frame`, per the project's
    /// standing rule, and rather than a hardcoded y so it survives the house
    /// being moved or resized in the Scene Editor.
    func installHealthBar() {
        guard let houseNode else { return }

        let spriteHeight = houseNode.size.height * abs(houseNode.yScale)
        let bottomOffset = -spriteHeight * houseNode.anchorPoint.y - 46
        barSize.width = min(max(houseNode.size.width * 0.8, 320), 620)

        let container = SKNode()
        container.position = CGPoint(x: 0, y: bottomOffset)
        // Well above the enemy layer so a creature standing on the house can't
        // cover the one readout the player needs at that exact moment.
        container.zPosition = 200
        houseNode.addChild(container)

        // A dark track with a light stroke: the bar has to stay legible over
        // whatever tileset happens to be under the house, and a
        // dark-behind-bright pairing does that on any hue.
        let track = SKShapeNode(rectOf: CGSize(width: barSize.width + 10,
                                               height: barSize.height + 10),
                                cornerRadius: 7)
        track.fillColor = Theme.scrim(alpha: 0.85)
        track.strokeColor = SKColor(white: 1.0, alpha: 0.35)
        track.lineWidth = 3
        container.addChild(track)

        // anchorPoint on the left edge is what lets the bar drain toward the
        // left instead of collapsing in from both sides.
        let fill = SKSpriteNode(color: Theme.healthy, size: barSize)
        fill.anchorPoint = CGPoint(x: 0, y: 0.5)
        fill.position = CGPoint(x: -barSize.width / 2, y: 0)
        fill.zPosition = 1
        container.addChild(fill)
        barFill = fill

        let value = SKLabelNode(text: "\(Int(maxHP))")
        value.fontName = Theme.fontBold
        value.fontSize = 30
        value.fontColor = Theme.textPrimary
        value.horizontalAlignmentMode = .center
        value.verticalAlignmentMode = .center
        value.position = CGPoint(x: 0, y: barSize.height + 22)
        value.zPosition = 2
        container.addChild(value)
        barValue = value

        refreshBar()
    }

    /// Animates the bar down instead of snapping it, so a hit registers as a
    /// visible drain. Short enough that rapid successive hits still read as
    /// separate events.
    private func refreshBar() {
        guard let barFill else { return }
        let fraction = max(hpFraction, 0)

        barFill.removeAction(forKey: "hpDrain")
        barFill.run(.resize(toWidth: max(barSize.width * fraction, 0.01), duration: 0.18),
                    withKey: "hpDrain")
        barFill.color = Theme.healthColor(forFraction: fraction)

        barValue?.text = "\(Int(currentHP.rounded()))"
        barValue?.fontColor = fraction <= Theme.dangerThreshold ? Theme.danger : Theme.textPrimary
    }

    // MARK: - Damage

    func takeDamage(_ amount: CGFloat) {
        guard !isDestroyed, amount > 0 else { return }

        currentHP = max(currentHP - amount, 0)
        flashHouse()
        refreshBar()
        onDamaged?(amount)

        if currentHP <= 0 {
            isDestroyed = true
            onDestroyed?()
        }
    }

    /// A short red pulse on the house sprite. Keyed so overlapping hits
    /// restart the flash instead of stacking colorize actions that fight
    /// each other over colorBlendFactor. The bar is a child of the house but
    /// unaffected — colorize doesn't inherit.
    private func flashHouse() {
        guard let houseNode else { return }
        houseNode.removeAction(forKey: "damageFlash")
        houseNode.run(.sequence([
            .colorize(with: Theme.danger, colorBlendFactor: 0.7, duration: 0.05),
            .colorize(withColorBlendFactor: 0, duration: 0.25)
        ]), withKey: "damageFlash")
    }
}
