//
//  MenuUI.swift
//  LastHearth
//
//  Created by on 10/09/26.
//

import SpriteKit

/// Shared builders for every non-gameplay screen: the intro, the tutorial
/// cards, and the results overlay. Same reasoning as Theme — three screens
/// each hand-rolling their own label sizes and button shapes is three
/// screens that slowly stop looking like the same game. Theme owns colour,
/// this owns type scale and component shape.
///
/// All sizes are in GameScene's design space (2532 × 1170), because every
/// screen is presented with the same scale mode. A "42pt" body label here
/// lands at the same on-screen size as a 42pt label in the HUD.
enum MenuUI {

    /// GameScene.sks was authored at this size with anchorPoint (0.5, 0.5).
    /// The code-built screens declare the same size so one set of layout
    /// numbers works everywhere; GameScene verifies its .sks still matches on
    /// load, so resizing the scene in the editor surfaces as a warning
    /// instead of silently shifting every menu.
    static let designSize = CGSize(width: 2532, height: 1170)

    // MARK: - Type scale

    enum TextStyle {
        case title, heading, body, caption, button

        var fontSize: CGFloat {
            switch self {
            case .title:   return 116
            case .heading: return 64
            case .body:    return 42
            case .caption: return 34
            case .button:  return 50
            }
        }

        var fontName: String {
            switch self {
            case .body, .caption: return Theme.fontMedium
            default: return Theme.fontBold
            }
        }
    }

    static func label(_ text: String,
                      style: TextStyle,
                      color: SKColor = Theme.textPrimary) -> SKLabelNode {
        let node = SKLabelNode(text: text)
        node.fontName = style.fontName
        node.fontSize = style.fontSize
        node.fontColor = color
        node.horizontalAlignmentMode = .center
        node.verticalAlignmentMode = .center
        return node
    }

    /// Wrapping label for tutorial copy. SKLabelNode only wraps when it has
    /// both `numberOfLines = 0` and an explicit `preferredMaxLayoutWidth`;
    /// omitting either one silently gives a single overflowing line.
    static func paragraph(_ text: String,
                          width: CGFloat,
                          style: TextStyle = .body,
                          color: SKColor = Theme.textSecondary) -> SKLabelNode {
        let node = label(text, style: style, color: color)
        node.numberOfLines = 0
        node.preferredMaxLayoutWidth = width
        node.lineBreakMode = .byWordWrapping
        node.verticalAlignmentMode = .center
        return node
    }

    // MARK: - Surfaces

    /// Oversized on purpose: `.aspectFill` crops the scene, so a scrim sized
    /// exactly to the design space can leave uncovered edges on device aspect
    /// ratios wider or taller than 2532 × 1170.
    static func fullScreenScrim(designSize: CGSize, alpha: CGFloat = 0.82) -> SKSpriteNode {
        SKSpriteNode(color: Theme.scrim(alpha: alpha),
                     size: CGSize(width: designSize.width * 2, height: designSize.height * 2))
    }

    static func panel(size: CGSize, cornerRadius: CGFloat = 28) -> SKShapeNode {
        let node = SKShapeNode(rectOf: size, cornerRadius: cornerRadius)
        node.fillColor = Theme.panel
        node.strokeColor = Theme.panelStroke
        node.lineWidth = 3
        return node
    }

    // MARK: - Buttons

    /// Buttons are identified by name rather than by held references, so a
    /// screen's touch handler is a `switch` on a string instead of a chain of
    /// `===` comparisons against stored nodes.
    ///
    /// The prefix is what makes hit-testing reliable: a touch usually lands on
    /// the button's *label or background*, not the container, so
    /// `buttonName(at:)` walks up the tree looking for this marker.
    static let buttonNamePrefix = "btn:"

    enum ButtonStyle {
        /// Filled amber, dark text — the one obvious action on a screen.
        case primary
        /// Translucent white, white text — secondary actions like Skip, which
        /// shouldn't compete with the primary for attention.
        case subtle

        var fill: SKColor {
            switch self {
            case .primary: return Theme.buttonFill
            case .subtle:  return Theme.buttonSubtleFill
            }
        }

        var textColor: SKColor {
            switch self {
            case .primary: return Theme.buttonText
            case .subtle:  return Theme.buttonSubtleText
            }
        }

        var strokeColor: SKColor {
            switch self {
            case .primary: return .clear
            case .subtle:  return Theme.panelStroke
            }
        }
    }

    static func button(_ title: String,
                       id: String,
                       style: ButtonStyle = .primary,
                       size: CGSize = CGSize(width: 460, height: 112),
                       textStyle: TextStyle = .button) -> SKNode {
        let container = SKNode()
        container.name = buttonNamePrefix + id

        let background = SKShapeNode(rectOf: size, cornerRadius: size.height / 2)
        background.fillColor = style.fill
        background.strokeColor = style.strokeColor
        background.lineWidth = 3
        container.addChild(background)

        let titleLabel = label(title, style: textStyle, color: style.textColor)
        container.addChild(titleLabel)

        return container
    }

    /// Returns the id of the button under `point`, or nil. Walks up from
    /// whatever node was actually hit so a touch on the label or the pill
    /// background still resolves to the button it belongs to.
    static func buttonID(at point: CGPoint, in root: SKNode) -> String? {
        for hit in root.nodes(at: point) {
            var candidate: SKNode? = hit
            while let node = candidate {
                if let name = node.name, name.hasPrefix(buttonNamePrefix) {
                    return String(name.dropFirst(buttonNamePrefix.count))
                }
                candidate = node.parent
            }
        }
        return nil
    }

    /// Quick squash so a press registers before the screen changes. Runs the
    /// handler on completion rather than immediately, so the feedback is
    /// actually seen instead of being cut off by the transition.
    static func runPressFeedback(on node: SKNode, then handler: @escaping () -> Void) {
        node.removeAllActions()
        node.run(.sequence([
            .scale(to: 0.94, duration: 0.06),
            .scale(to: 1.0, duration: 0.08),
            .run(handler)
        ]))
    }

    /// The "tap to continue" pulse shared by the intro and the results screen.
    static func attachIdlePulse(to node: SKNode) {
        node.run(.repeatForever(.sequence([
            .fadeAlpha(to: 0.35, duration: 0.7),
            .fadeAlpha(to: 1.0, duration: 0.7)
        ])))
    }
}
