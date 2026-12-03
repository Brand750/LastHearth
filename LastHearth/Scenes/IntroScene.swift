//
//  IntroScene.swift
//  LastHearth
//
//  Created by on 10/09/26.
//

import SpriteKit

/// Title screen. Built entirely in code rather than as a second .sks —
/// it's a handful of centred labels and one button, which is far easier to
/// keep aligned with arithmetic than by dragging nodes, and it shares the
/// exact type scale and colours the results screen already uses via MenuUI.
///
/// Reuses the battlefield art as a dimmed backdrop so the title screen looks
/// like it belongs to the game behind it instead of being a separate app.
final class IntroScene: SKScene {

    private enum ButtonID {
        static let play = "play"
    }

    static func make() -> IntroScene {
        let scene = IntroScene(size: MenuUI.designSize)
        scene.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        scene.scaleMode = .aspectFill
        return scene
    }

    override func didMove(to view: SKView) {
        backgroundColor = .black
        buildBackdrop()
        buildContent()
        AudioController.shared.playMusic(.intro)
    }

    // MARK: - Layout

    private func buildBackdrop() {
        // Scaled to cover the design space: the source art is 1672 × 940,
        // narrower than the scene, so without this the edges show through.
        let backdrop = SKSpriteNode(imageNamed: "Background")
        let coverScale = max(size.width / backdrop.size.width,
                             size.height / backdrop.size.height)
        backdrop.setScale(coverScale)
        backdrop.zPosition = 0
        addChild(backdrop)

        let scrim = MenuUI.fullScreenScrim(designSize: size, alpha: 0.67)
        scrim.zPosition = 1
        addChild(scrim)
    }

    private func buildContent() {
        let title = MenuUI.label("LAST HEARTH", style: .title, color: Theme.accent)
        title.position = CGPoint(x: 0, y: 180)
        title.zPosition = 10
        addChild(title)

        let tagline = MenuUI.label("Five waves. One house. Make every shot count.",
                                   style: .body, color: Theme.textSecondary)
        tagline.position = CGPoint(x: 0, y: 70)
        tagline.zPosition = 10
        addChild(tagline)

        // Bottom centre, where a thumb already rests in landscape. No idle
        // pulse: it's the only control on the screen, so it doesn't need to
        // compete for attention, and a static button reads as more solid.
        let play = MenuUI.button("PLAY", id: ButtonID.play, style: .primary)
        play.position = CGPoint(x: 0, y: -370)
        play.zPosition = 10
        addChild(play)

        let hint = MenuUI.label("A quick tutorial comes first",
                                style: .caption, color: Theme.textSecondary)
        hint.position = CGPoint(x: 0, y: -470)
        hint.zPosition = 10
        addChild(hint)
    }

    // MARK: - Input

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)

        guard MenuUI.buttonID(at: location, in: self) == ButtonID.play,
              let button = childNode(withName: MenuUI.buttonNamePrefix + ButtonID.play)
        else { return }

        MenuUI.runPressFeedback(on: button) { [weak self] in
            self?.presentTutorial()
        }
    }

    /// The intro track deliberately keeps playing into the tutorial —
    /// AudioController is a singleton precisely so this handoff doesn't cut
    /// the music. GameScene is what switches to the battle track.
    private func presentTutorial() {
        guard let view else { return }
        view.presentScene(TutorialScene.make(), transition: .fade(withDuration: 0.45))
    }
}
