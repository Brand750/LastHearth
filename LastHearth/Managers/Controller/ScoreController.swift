//
//  ScoreController.swift
//  LastHearth
//
//  Created by on 09/09/26.
//

import CoreGraphics

/// Owns the run's score and nothing else. Unlike WeaponController and
/// WaveManager this is a plain class, not an SKNode — it has no timing to
/// do, so there's no reason for it to live in the node tree. It reports
/// changes through the same callback seam every other controller uses, so
/// the HUD can stay ignorant of scoring rules and scoring can stay
/// ignorant of labels.
final class ScoreController {

    /// Straight from the design doc: a precise shot is worth five ordinary
    /// ones. That gap is the whole incentive behind the perfect-shot
    /// mechanic, so it's stated here as a value rather than buried in a
    /// call site.
    static let normalKillPoints = 10
    static let perfectKillPoints = 50

    /// End-of-run bonus per point of house HP still standing, so playing
    /// defensively is rewarded rather than just surviving.
    static let bonusPerRemainingHousePoint = 5

    private(set) var score = 0
    private(set) var kills = 0
    private(set) var perfectKills = 0
    private(set) var houseBonus = 0

    var onScoreChanged: ((Int) -> Void)?

    /// `wasPerfect` is the same flag CombatResolver already produces, so
    /// the fire path doesn't have to re-derive what kind of hit it was.
    func registerKill(wasPerfect: Bool) {
        kills += 1
        if wasPerfect {
            perfectKills += 1
            score += Self.perfectKillPoints
        } else {
            score += Self.normalKillPoints
        }
        onScoreChanged?(score)
    }

    /// Called once at the end of a won run. Returns the bonus it added so
    /// the results screen can show it broken out from the kill score
    /// instead of only showing the combined total.
    @discardableResult
    func applyHouseBonus(remainingHP: CGFloat) -> Int {
        let bonus = Int(max(remainingHP, 0)) * Self.bonusPerRemainingHousePoint
        houseBonus = bonus
        score += bonus
        onScoreChanged?(score)
        return bonus
    }
}
