//
//  EnemyType.swift
//  LastHearth
//
//  Created by on 08/09/26.
//

import CoreGraphics
import Foundation // TimeInterval, for the animation pacing values below

/// All per-creature data lives here as plain values. Adding a fifth enemy
/// later is one new case in this enum — EnemyNode's logic never changes.
enum EnemyType: CaseIterable {
    case abomination, catto, madGhost, mage

    /// Matches the .spriteatlas folder name exactly.
    var atlasName: String {
        switch self {
        case .abomination: return "Abomination"
        case .catto: return "Catto"
        case .madGhost: return "MadGhost"
        case .mage: return "Mage"
        }
    }

    /// The shared filename stem every animation of this creature starts
    /// with. The asset pack turned out to be regular — `AbomWalk1`,
    /// `AbomHit1`, `AbomDeath1`, `AbomAttack1` — so animation prefixes are
    /// derived from this single value rather than restated four times per
    /// creature. Note the stem is NOT always the case name: Catto's files
    /// are all `Cat*`.
    var assetPrefix: String {
        switch self {
        case .abomination: return "Abom"
        case .catto: return "Cat"
        case .madGhost: return "MadGhost"
        case .mage: return "Mage"
        }
    }

    var walkFramePrefix: String { assetPrefix + "Walk" }
    var hitFramePrefix: String { assetPrefix + "Hit" }
    var deathFramePrefix: String { assetPrefix + "Death" }
    var attackFramePrefix: String { assetPrefix + "Attack" }

    /// All four types ship 4 walk frames, 2 hit frames and 9 death frames.
    /// Attack lengths genuinely differ per creature, so that one is a
    /// switch. Frame counts are read off the atlas contents, not guessed —
    /// asking SKTextureAtlas for a texture that doesn't exist logs an
    /// error and hands back a placeholder, so these have to be exact.
    var walkFrameCount: Int { 4 }
    var hitFrameCount: Int { 2 }
    var deathFrameCount: Int { 9 }

    var attackFrameCount: Int {
        switch self {
        case .abomination: return 9
        case .catto: return 6
        case .madGhost: return 12
        case .mage: return 10
        }
    }

    var frameSize: CGSize {
        switch self {
        case .abomination: return CGSize(width: 448, height: 192)
        case .catto: return CGSize(width: 240, height: 160)
        case .madGhost: return CGSize(width: 256, height: 256)
        case .mage: return CGSize(width: 364, height: 156)
        }
    }

    var maxHealth: CGFloat {
        switch self {
        case .abomination: return 40
        case .catto: return 15
        case .madGhost: return 25
        case .mage: return 20
        }
    }

    /// Points per second. These are first-guess numbers — tune them once
    /// you can see enemies walking side by side; that's easier to judge by
    /// eye than to derive on paper.
    var moveSpeed: CGFloat {
        switch self {
        case .abomination: return 40
        case .catto: return 90
        case .madGhost: return 60
        case .mage: return 50
        }
    }

    /// How much house HP this creature takes off when it lands its attack.
    /// Scaled roughly inversely to speed: Catto swarms you cheaply, an
    /// Abomination is slow but each one that gets through really hurts.
    /// House HP is 100, so a single wave 5 leak-through is survivable but
    /// four is not.
    var damageToHouse: CGFloat {
        switch self {
        case .abomination: return 20
        case .catto: return 6
        case .madGhost: return 10
        case .mage: return 12
        }
    }

    // MARK: - Animation pacing

    /// Seconds per frame, per animation. Walk is the slowest (a loop you
    /// see constantly), hit is fast and snappy so the flinch reads as an
    /// impact rather than a pause, death is slower so it has weight.
    var walkFrameDuration: TimeInterval { 0.12 }
    var hitFrameDuration: TimeInterval { 0.05 }
    var deathFrameDuration: TimeInterval { 0.07 }
    var attackFrameDuration: TimeInterval { 0.06 }
}
