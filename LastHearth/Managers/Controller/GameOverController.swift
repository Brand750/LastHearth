//
//  GameOverController.swift
//  LastHearth
//
//  Created by on 09/09/26.
//

import SpriteKit

/// End-of-run screen for both outcomes the design doc defines: house HP
/// above zero after wave 5 is a win, house HP at zero is a loss.
///
/// The overlay is parented to the camera, not the scene, so it stays
/// screen-centred regardless of camera position — the same reason most
/// SpriteKit projects hang fixed UI off the camera node. All type and
/// component styling comes from MenuUI, so this screen, the title screen and
/// the tutorial cards stay visually identical by construction.
final class GameOverController {

    /// Everything the screen needs, gathered by GameScene at the moment the
    /// run ends. Passing a value in keeps this type from having to reach
    /// back into ScoreController, HouseController and WaveManager to
    /// assemble its own text.
    struct Result {
        let didWin: Bool
        let waveReached: Int
        let totalWaves: Int
        let kills: Int
        let perfectKills: Int
        let houseBonus: Int
        let finalScore: Int
    }

    private enum ButtonID {
        static let again = "again"
        static let menu = "menu"
    }

    private weak var camera: SKCameraNode?
    private let screenSize: CGSize
    private var overlay: SKNode?

    /// Taps are ignored for a beat after the screen appears. Without this,
    /// the very touch-release that fired the killing shot — or the finger
    /// still down when the house fell — instantly restarts the game before
    /// the player has read anything.
    private var acceptsInput = false

    private(set) var isPresented = false

    var onRestart: (() -> Void)?
    var onMainMenu: (() -> Void)?

    init(camera: SKCameraNode?, screenSize: CGSize) {
        self.camera = camera
        self.screenSize = screenSize
    }

    func present(_ result: Result) {
        guard !isPresented, let camera else { return }
        isPresented = true

        let root = SKNode()
        root.zPosition = 1_000
        root.alpha = 0
        camera.addChild(root)
        overlay = root

        let scrim = MenuUI.fullScreenScrim(designSize: screenSize, alpha: 0.86)
        scrim.zPosition = 0
        root.addChild(scrim)

        let accent = result.didWin ? Theme.accent : Theme.danger

        let title = MenuUI.label(result.didWin ? "THE HEARTH HOLDS" : "THE HEARTH FALLS",
                                 style: .title, color: accent)
        title.position = CGPoint(x: 0, y: 380)
        title.zPosition = 1
        root.addChild(title)

        let subtitleText = result.didWin
            ? "All \(result.totalWaves) waves cleared"
            : "Fell on wave \(result.waveReached) of \(result.totalWaves)"
        let subtitle = MenuUI.label(subtitleText, style: .body, color: Theme.textSecondary)
        subtitle.position = CGPoint(x: 0, y: 280)
        subtitle.zPosition = 1
        root.addChild(subtitle)

        // Broken out rather than showing only the total, so the player can
        // see that precision paid — which is the behaviour the scoring is
        // there to encourage in the first place.
        let rows: [(String, String)] = [
            ("Kills", "\(result.kills)"),
            ("Perfect shots", "\(result.perfectKills)"),
            ("House bonus", "\(result.houseBonus)")
        ]
        var cursorY: CGFloat = 160
        for (name, value) in rows {
            let row = statRow(name: name, value: value, width: screenSize.width * 0.38)
            row.position = CGPoint(x: 0, y: cursorY)
            row.zPosition = 1
            root.addChild(row)
            cursorY -= 74
        }

        let total = MenuUI.label("SCORE  \(result.finalScore)", style: .heading, color: accent)
        total.position = CGPoint(x: 0, y: -80)
        total.zPosition = 1
        root.addChild(total)

        let again = MenuUI.button("PLAY AGAIN", id: ButtonID.again, style: .primary)
        again.position = CGPoint(x: -250, y: -250)
        again.zPosition = 1
        root.addChild(again)

        let menu = MenuUI.button("MAIN MENU", id: ButtonID.menu, style: .subtle)
        menu.position = CGPoint(x: 250, y: -250)
        menu.zPosition = 1
        root.addChild(menu)

        root.run(.sequence([
            .fadeIn(withDuration: 0.35),
            .wait(forDuration: 0.25),
            .run { [weak self] in self?.acceptsInput = true }
        ]))
    }

    /// Returns true if the touch belongs to this screen, so GameScene knows
    /// not to also treat it as an aim/fire input. Note it returns true for
    /// *any* touch while presented, including taps that miss both buttons —
    /// the battlefield underneath is no longer live, so nothing should fall
    /// through to it.
    @discardableResult
    func handleTouch(at scenePoint: CGPoint, from scene: SKScene) -> Bool {
        guard isPresented, let overlay else { return false }
        guard acceptsInput else { return true }

        let localPoint = overlay.convert(scenePoint, from: scene)
        guard let id = MenuUI.buttonID(at: localPoint, in: overlay),
              let button = overlay.childNode(withName: MenuUI.buttonNamePrefix + id)
        else { return true }

        acceptsInput = false
        MenuUI.runPressFeedback(on: button) { [weak self] in
            switch id {
            case ButtonID.again: self?.onRestart?()
            case ButtonID.menu:  self?.onMainMenu?()
            default: break
            }
        }
        return true
    }

    func dismiss() {
        overlay?.removeFromParent()
        overlay = nil
        isPresented = false
        acceptsInput = false
    }

    // MARK: - Builders

    /// Name left, value right, so the numbers line up in a column instead of
    /// wandering with the length of each label.
    private func statRow(name: String, value: String, width: CGFloat) -> SKNode {
        let row = SKNode()

        let nameLabel = MenuUI.label(name, style: .body, color: Theme.textSecondary)
        nameLabel.horizontalAlignmentMode = .left
        nameLabel.position = CGPoint(x: -width / 2, y: 0)
        row.addChild(nameLabel)

        let valueLabel = MenuUI.label(value, style: .body, color: Theme.textPrimary)
        valueLabel.horizontalAlignmentMode = .right
        valueLabel.position = CGPoint(x: width / 2, y: 0)
        row.addChild(valueLabel)

        return row
    }
}
