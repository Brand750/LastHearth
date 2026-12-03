# Last Hearth

> **Five waves. One house. Make every shot count.**

[![Last Hearth](docs/banner.png)](https://www.linkedin.com/posts/brandon-nathan-haliman_wonder-c9s1-appledeveloperacademybinustangerang-activity-7503889734503411712-6IJa?utm_source=share&utm_medium=member_desktop&rcm=ACoAAEbtAWgBMXb3Lkv-GfNgysaUnLQ1gJYweCc)

**📣 [Read the project post on LinkedIn](https://www.linkedin.com/posts/brandon-nathan-haliman_wonder-c9s1-appledeveloperacademybinustangerang-activity-7503889734503411712-6IJa?utm_source=share&utm_medium=member_desktop&rcm=ACoAAEbtAWgBMXb3Lkv-GfNgysaUnLQ1gJYweCc)**

Last Hearth is a pixel-art wave-defense game for iPhone and iPad, built with **SpriteKit** and **GameplayKit** in Swift. Waves of creatures crawl out of the forest toward the last house standing. You have six rounds, a reticle, and a steady hand. Built for the *Wonder* challenge at the Apple Developer Academy @ BINUS Tangerang (Cohort 9).

## Screenshots

| Title | Wave 1 | Wave 4 |
|:---:|:---:|:---:|
| ![Title screen](docs/screenshots/title.jpg) | ![Wave 1](docs/screenshots/wave1.jpg) | ![Wave 4](docs/screenshots/wave4.jpg) |

## How to play

- **Defend the hearth.** The bar under the house is its health. Every enemy that reaches it takes a bite out of that bar.
- **Aim.** Touch and drag anywhere to move the reticle. It rides above your finger so your target stays visible.
- **Fire.** Lift your finger to shoot. You have six rounds per magazine.
- **Reload.** Release on an empty magazine to reload. You can't fire until the ring fills, so reload early.
- **The Perfect Shot.** Hit an enemy dead center for heavy damage and 50 points instead of 10. The world also drops into slow motion for a moment.
- **Hold the line.** Survive all five waves. Health left over at the end turns into bonus points.

## Enemies

| Enemy | Health | Notes |
|---|---|---|
| Catto | 15 | Fast, shows up in every wave |
| Mage | 20 | Arrives from wave 2 |
| Mad Ghost | 25 | Arrives from wave 3 |
| Abomination | 40 | Slow and tanky, dominates wave 5 |

## Project structure

```
LastHearth/
├── Scenes/            IntroScene (title), TutorialScene, GameScene
├── Managers/          Wave data & state machine, enemy types, combat, theme, menu UI
│   └── Controller/    Aim, weapon, HUD, house, effects, perfect shot, score, audio, game over
├── Assets.xcassets/   Background, house, app icon, enemy sprite atlases
└── Sound/             Music and SFX
```

The wave flow runs on a GameplayKit `GKStateMachine` (`WaveStates.swift`). Waves are plain data in `WaveDefinition.swift`, and all per-enemy tuning lives in the `EnemyType` enum, so adding a wave or an enemy doesn't touch the game loop.

## Building

Requirements: Xcode 26+ and an iOS 26.5+ simulator or device.

1. **Get the enemy sprites.** The four enemies use AshDeal's [Horror Pixel Art Enemy Pack](https://ashdeal.itch.io). Its license doesn't allow redistribution, so the frames aren't in this repo. Only the atlas definitions are. Download the pack, then run:
   ```bash
   scripts/setup_sprites.sh "/path/to/Horror Enemy Pack"
   ```
   The script copies each frame from the pack's `Separated Frames` folders into the matching `.imageset`.
2. Open `LastHearth.xcodeproj`.
3. Under **Signing & Capabilities**, select your own team and change the bundle identifier if needed.
4. Build and run. The game is landscape-only.

## Credits

- Enemy sprites: [Horror Pixel Art Enemy Pack](https://ashdeal.itch.io) by **AshDeal** (not included, see above)
- Built at the **Apple Developer Academy @ BINUS Tangerang**, Cohort 9, Challenge 6 (*Wonder*)

## License

The source code is © the author. All rights reserved unless a license is added. Third-party assets remain under their original creators' licenses.
