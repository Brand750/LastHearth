//
//  WaveDefinition.swift
//  LastHearth
//
//  Created by on 09/09/26.
//

import Foundation

/// Pure data: which enemies spawn this wave, how fast, and how long to
/// wait before the wave begins. No boss asset exists yet, so wave 5 is
/// the heaviest mix of the four existing types rather than a dedicated
/// boss — swap in a real boss type here the moment that asset exists.
struct WaveDefinition {
    let enemyCounts: [EnemyType: Int]
    let spawnInterval: TimeInterval
    let delayBeforeStart: TimeInterval

    static let all: [WaveDefinition] = [
        WaveDefinition(enemyCounts: [.catto: 6],
                       spawnInterval: 2.2, delayBeforeStart: 3.0),
        WaveDefinition(enemyCounts: [.catto: 8, .mage: 4],
                       spawnInterval: 1.0, delayBeforeStart: 2.5),
        WaveDefinition(enemyCounts: [.catto: 6, .mage: 3, .madGhost: 4],
                       spawnInterval: 0.9, delayBeforeStart: 1.5),
        WaveDefinition(enemyCounts: [.mage: 3, .madGhost: 3, .abomination: 1, .catto: 3],
                       spawnInterval: 0.5, delayBeforeStart: 2.0),
        WaveDefinition(enemyCounts: [.abomination: 10, .madGhost: 4, .mage: 7, .catto: 3],
                       spawnInterval: 0.8, delayBeforeStart: 5.0)
    ]
}
