//
//  Theme.swift
//  LastHearth
//
//  Created by on 08/09/26.
//

import SpriteKit

/// Single source of truth for colour. Without this, AimController,
/// EffectsController, HUDController and every menu screen would each pick
/// their own hex value and drift apart visually over time.
///
/// Organised as design tokens (brand / text / surface / state) rather than
/// one flat list of colours, because the useful question at a call site is
/// "what role does this play" — not "which orange was it". Anything drawn
/// over the battlefield art is chosen for luminance contrast first and hue
/// second: a mid-tone forest tileset will swallow a mid-tone colour of any
/// hue, so readable UI here means going clearly lighter or clearly darker
/// than the art, never sitting alongside it.
enum Theme {

    // MARK: - Brand

    /// Warm amber — the hearth. Used for branding, HUD accents and buttons.
    static let accent = SKColor(red: 0.98, green: 0.71, blue: 0.29, alpha: 1.0)

    /// The reticle and the reload ring. Deliberately a lighter, more
    /// saturated gold than `accent`: the cursor is the one element that has
    /// to stay findable while it moves across every part of the background,
    /// so it's pushed up the luminance scale until it separates from the
    /// mid-green tileset. Kept in the amber family so it still reads as part
    /// of the same game rather than a debug overlay.
    static let reticle = SKColor(red: 1.0, green: 0.85, blue: 0.35, alpha: 1.0)

    /// Near-white with a warm tint, used only for the instant of firing —
    /// bright enough to read as a "flash" against the amber aim line.
    static let tracer = SKColor(red: 1.0, green: 0.97, blue: 0.90, alpha: 1.0)

    // MARK: - Text

    static let textPrimary = SKColor.white
    static let textSecondary = SKColor(white: 1.0, alpha: 0.72)

    // MARK: - Surfaces

    /// Card/panel background for menus and tutorial steps. Near-black rather
    /// than a tinted grey so body text on top always clears a comfortable
    /// contrast ratio no matter what art is behind the panel.
    static let panel = SKColor(red: 0.05, green: 0.06, blue: 0.08, alpha: 0.90)
    static let panelStroke = SKColor(white: 1.0, alpha: 0.16)

    /// Backdrop fill used behind HUD chrome and full-screen overlays.
    static func scrim(alpha: CGFloat) -> SKColor {
        SKColor(white: 0.02, alpha: alpha)
    }

    // MARK: - Buttons

    static let buttonFill = SKColor(red: 0.98, green: 0.71, blue: 0.29, alpha: 1.0)

    /// Very dark brown on amber. Dark-on-light is what makes a filled button
    /// read as the primary action — white text on this amber would be the
    /// weaker pairing by a wide margin.
    static let buttonText = SKColor(red: 0.11, green: 0.08, blue: 0.03, alpha: 1.0)

    static let buttonSubtleFill = SKColor(white: 1.0, alpha: 0.14)
    static let buttonSubtleText = SKColor.white

    // MARK: - Health states

    /// Three-step health colouring, so the HP bar communicates urgency by
    /// colour before the player has to read its length. Each one is high
    /// luminance because the bar sits on a dark track over dark art.
    static let healthy = SKColor(red: 0.45, green: 0.85, blue: 0.38, alpha: 1.0)
    static let warning = SKColor(red: 1.00, green: 0.78, blue: 0.25, alpha: 1.0)
    static let danger  = SKColor(red: 0.96, green: 0.36, blue: 0.30, alpha: 1.0)

    /// Fraction of max HP at or below which the bar switches colour.
    static let warningThreshold: CGFloat = 0.6
    static let dangerThreshold: CGFloat = 0.3

    static func healthColor(forFraction fraction: CGFloat) -> SKColor {
        if fraction <= dangerThreshold { return danger }
        if fraction <= warningThreshold { return warning }
        return healthy
    }

    // MARK: - Type

    /// One font family, two weights. Named here so a font swap is a
    /// one-file change rather than a hunt through every label.
    static let fontBold = "AvenirNext-Bold"
    static let fontMedium = "AvenirNext-DemiBold"
}
