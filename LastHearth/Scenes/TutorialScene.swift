//
//  TutorialScene.swift
//  LastHearth
//
//  Created by on 10/09/26.
//

import SpriteKit

/// A short card-based tutorial between the title screen and the first wave.
/// Deliberately not interactive-in-place: teaching by overlaying prompts on a
/// live battlefield would mean pausing waves, gating input per step, and
/// threading tutorial state through GameScene — a lot of coupling for six
/// sentences. Cards keep the explanation entirely outside the game loop, and
/// GameScene stays unaware the tutorial exists.
final class TutorialScene: SKScene {

    private struct Step {
        let heading: String
        let body: String
    }

    /// Ordered so the player learns what's at stake before the controls, then
    /// the reward mechanic last — the pillars from the design doc in the order
    /// they matter during a first run.
    private let steps: [Step] = [
        Step(heading: "DEFEND THE HEARTH",
             body: "Waves of creatures are coming for your house. The bar beneath the house is its health, every enemy that reaches it takes a bite out of that bar. Empty the bar and the run is over."),
        Step(heading: "AIM",
             body: "Touch anywhere and drag to move the reticle. It rides above your finger, so whatever you're aiming at is never hidden under your hand."),
        Step(heading: "FIRE",
             body: "Lift your finger to shoot. The row of dots under AMMO is your magazine, six rounds, and the shot lands the instant you release."),
        Step(heading: "RELOAD",
             body: "Release on an empty magazine to reload. The ring fills as it loads and you can't fire until it finishes, so reload while they're still far away,  not once they're on top of you."),
        Step(heading: "THE PERFECT SHOT",
             body: "Hit an enemy dead centre and you'll deal heavy damage, score 50 instead of 10, and the world drops into slow motion for a moment. Precision beats volume."),
        Step(heading: "HOLD THE LINE",
             body: "Survive all five waves with the house still standing. Health you have left over is worth bonus points, so don't just survive, defend.")
    ]

    private enum ButtonID {
        static let skip = "skip"
    }

    private var stepIndex = 0
    private var headingLabel: SKLabelNode!
    private var bodyLabel: SKLabelNode!
    private var promptLabel: SKLabelNode!
    private var stepDots: [SKShapeNode] = []

    private let panelSize = CGSize(width: 1680, height: 460)
    private let panelCenterY: CGFloat = 20

    static func make() -> TutorialScene {
        let scene = TutorialScene(size: MenuUI.designSize)
        scene.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        scene.scaleMode = .aspectFill
        return scene
    }

    override func didMove(to view: SKView) {
        backgroundColor = .black
        buildBackdrop()
        buildCard()
        buildChrome()
        showStep(0)
    }

    // MARK: - Layout

    private func buildBackdrop() {
        let backdrop = SKSpriteNode(imageNamed: "Background")
        let coverScale = max(size.width / backdrop.size.width,
                             size.height / backdrop.size.height)
        backdrop.setScale(coverScale)
        backdrop.zPosition = 0
        addChild(backdrop)

        let scrim = MenuUI.fullScreenScrim(designSize: size, alpha: 0.7)
        scrim.zPosition = 1
        addChild(scrim)
    }

    private func buildCard() {
        let panel = MenuUI.panel(size: panelSize)
        panel.position = CGPoint(x: 0, y: panelCenterY)
        panel.zPosition = 10
        addChild(panel)

        headingLabel = MenuUI.label("", style: .heading, color: Theme.accent)
        headingLabel.position = CGPoint(x: 0, y: panelCenterY + panelSize.height / 2 - 90)
        headingLabel.zPosition = 11
        addChild(headingLabel)

        // Inset from the panel edges so the copy never runs to the border.
        bodyLabel = MenuUI.paragraph("", width: panelSize.width - 200)
        bodyLabel.position = CGPoint(x: 0, y: panelCenterY - 40)
        bodyLabel.zPosition = 11
        addChild(bodyLabel)
    }

    private func buildChrome() {
        // Top right, clear of the card, matching where a dismiss control is
        // expected to sit on iOS.
        let skip = MenuUI.button("SKIP", id: ButtonID.skip, style: .subtle,
                                 size: CGSize(width: 260, height: 92),
                                 textStyle: .caption)
        skip.position = CGPoint(x: size.width / 2 - 190, y: size.height / 2 - 108)
        skip.zPosition = 20
        addChild(skip)

        for index in steps.indices {
            let dot = SKShapeNode(circleOfRadius: 9)
            dot.strokeColor = .clear
            let spacing: CGFloat = 40
            let startX = -CGFloat(steps.count - 1) * spacing / 2
            dot.position = CGPoint(x: startX + CGFloat(index) * spacing, y: -300)
            dot.zPosition = 12
            addChild(dot)
            stepDots.append(dot)
        }

        promptLabel = MenuUI.label("TAP TO CONTINUE", style: .caption, color: Theme.textSecondary)
        promptLabel.position = CGPoint(x: 0, y: -395)
        promptLabel.zPosition = 12
        addChild(promptLabel)
        MenuUI.attachIdlePulse(to: promptLabel)
    }

    // MARK: - Steps

    private func showStep(_ index: Int) {
        guard steps.indices.contains(index) else { return }
        stepIndex = index
        let step = steps[index]

        headingLabel.text = step.heading
        bodyLabel.text = step.body
        promptLabel.text = index == steps.count - 1 ? "TAP TO BEGIN" : "TAP TO CONTINUE"

        for (dotIndex, dot) in stepDots.enumerated() {
            dot.fillColor = dotIndex == index ? Theme.accent : Theme.buttonSubtleFill
        }

        // Re-fades the copy on each step so a change of text registers as a
        // change of screen rather than a silent swap.
        for label in [headingLabel, bodyLabel] {
            label?.removeAction(forKey: "stepFade")
            label?.alpha = 0
            label?.run(.fadeIn(withDuration: 0.22), withKey: "stepFade")
        }
    }

    private func advance() {
        if stepIndex + 1 < steps.count {
            showStep(stepIndex + 1)
        } else {
            startGame()
        }
    }

    // MARK: - Input

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)

        if MenuUI.buttonID(at: location, in: self) == ButtonID.skip,
           let skip = childNode(withName: MenuUI.buttonNamePrefix + ButtonID.skip) {
            MenuUI.runPressFeedback(on: skip) { [weak self] in self?.startGame() }
            return
        }

        advance()
    }

    private func startGame() {
        guard let view, let game = GameScene.makeFromFile() else {
            print("⚠️ TutorialScene: could not load GameScene.")
            return
        }
        view.presentScene(game, transition: .fade(with: .black, duration: 0.6))
    }
}
