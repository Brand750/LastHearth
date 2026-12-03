//
//  CombatResolver.swift
//  LastHearth
//
//  Created by on 09/09/26.
//

import CoreGraphics
import SpriteKit    // EnemyNode.position
import GameplayKit  // EnemyNode.agent.radius

/// Your gun is a hitscan weapon — the tracer is instantaneous, there's no
/// traveling bullet object to generate a physics contact over time. So
/// hit detection is a direct geometric check at the instant of firing,
/// not a physics simulation. This type is deliberately stateless: it just
/// takes a point and a list of enemies and returns what happened, which
/// makes it trivial to reason about (and test) in isolation from the
/// scene.
enum CombatResolver {

    enum HitResult {
        case perfect(EnemyNode, damage: CGFloat)
        case normal(EnemyNode, damage: CGFloat)
        case miss
    }

    static let normalDamage: CGFloat = 10
    static let perfectDamage: CGFloat = 25

    /// A shot within this fraction of an enemy's radius, measured from its
    /// exact center, counts as "perfect" — directly rewarding precise
    /// aiming rather than just landing anywhere on the body.
    static let perfectRadiusRatio: CGFloat = 0.35

    static func resolve(target: CGPoint, enemies: [EnemyNode]) -> HitResult {
        var closest: (enemy: EnemyNode, distance: CGFloat)?

        for enemy in enemies {
            let dx = enemy.position.x - target.x
            let dy = enemy.position.y - target.y
            let distance = (dx * dx + dy * dy).squareRoot()
            let hitRadius = CGFloat(enemy.agent.radius)

            guard distance <= hitRadius else { continue }
            if closest == nil || distance < closest!.distance {
                closest = (enemy, distance)
            }
        }

        guard let hit = closest else { return .miss }

        let perfectThreshold = CGFloat(hit.enemy.agent.radius) * perfectRadiusRatio
        if hit.distance <= perfectThreshold {
            return .perfect(hit.enemy, damage: perfectDamage)
        } else {
            return .normal(hit.enemy, damage: normalDamage)
        }
    }
}
