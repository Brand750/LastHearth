//
//  AudioController.swift
//  LastHearth
//
//  Created by on 10/09/26.
//

import AVFoundation
import CoreGraphics

/// All sound in one place: looping music plus the short one-shots.
///
/// This is the project's only singleton, and the reason is specific —
/// background music has to survive scene transitions. The intro track keeps
/// playing while IntroScene hands off to TutorialScene, and the battle track
/// keeps playing across a restart from the results screen into a fresh
/// GameScene. Scene-scoped ownership can't express that: the owner would be
/// deallocated mid-track. Everything else in the project stays
/// scene-scoped, as before.
///
/// Uses AVAudioPlayer rather than `SKAction.playSoundFileNamed`. The design
/// notes reached for SKAction first, which is right for fire-and-forget
/// effects, but it gives no volume control and no way to stop a sound that's
/// already playing — both of which music needs, and per-sound volume is what
/// keeps a gunshot from burying the score. Sticking to one API for all audio
/// also means mixing is tuned in one table instead of two places.
final class AudioController {

    static let shared = AudioController()

    // MARK: - Catalogue

    /// Filenames are declared once here. Note `bgmfinal` really does ship
    /// with an uppercase extension — the bundle is case-sensitive on device,
    /// so this has to match the file on disk exactly.
    enum Music: CaseIterable {
        case intro, battle

        var resource: (name: String, ext: String) {
            switch self {
            case .intro:  return ("introbgm", "mp3")
            case .battle: return ("bgmfinal", "MP3")
            }
        }

        /// Music sits well under the effects so gunshots stay punchy.
        var volume: Float {
            switch self {
            case .intro:  return 0.45
            case .battle: return 0.30
            }
        }
    }

    enum SFX: CaseIterable {
        case gunshot, reload, perfect

        var resource: (name: String, ext: String) {
            switch self {
            case .gunshot: return ("Gunshot", "mp3")
            case .reload:  return ("Reload", "mp3")
            case .perfect: return ("Swish", "mp3")
            }
        }

        var volume: Float {
            switch self {
            case .gunshot: return 0.55
            case .reload:  return 0.50
            case .perfect: return 0.70
            }
        }

        /// How many players to keep per effect. A single AVAudioPlayer can
        /// only play one instance at a time, so rapid fire needs a few to
        /// overlap instead of cutting itself off mid-shot.
        var voiceCount: Int {
            switch self {
            case .gunshot: return 5
            case .reload:  return 2
            case .perfect: return 3
            }
        }
    }

    // MARK: - State

    private var musicPlayer: AVAudioPlayer?
    private var currentMusic: Music?
    private var voices: [SFX: [AVAudioPlayer]] = [:]
    private var nextVoice: [SFX: Int] = [:]

    /// Master switch, for a future settings screen or a mute button.
    var isMuted = false {
        didSet { musicPlayer?.volume = isMuted ? 0 : (currentMusic?.volume ?? 0) }
    }

    private init() {
        configureSession()
        preloadEffects()
    }

    /// `.ambient` leaves whatever the player already had playing alone, which
    /// is what Apple asks of games — a game shouldn't silence someone's
    /// podcast just by launching.
    private func configureSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("⚠️ AudioController: could not configure audio session — \(error.localizedDescription)")
        }
    }

    /// Decoding an mp3 on the first shot fired would cost a visible hitch, so
    /// every voice is built and prepared up front.
    private func preloadEffects() {
        for sfx in SFX.allCases {
            let players = (0..<sfx.voiceCount).compactMap { _ in makePlayer(for: sfx.resource, volume: sfx.volume) }
            if players.isEmpty {
                print("⚠️ AudioController: missing sound '\(sfx.resource.name).\(sfx.resource.ext)'.")
            }
            voices[sfx] = players
            nextVoice[sfx] = 0
        }
    }

    private func makePlayer(for resource: (name: String, ext: String), volume: Float) -> AVAudioPlayer? {
        guard let url = Bundle.main.url(forResource: resource.name, withExtension: resource.ext) else {
            return nil
        }
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.volume = volume
            player.prepareToPlay()
            return player
        } catch {
            print("⚠️ AudioController: could not load '\(resource.name)' — \(error.localizedDescription)")
            return nil
        }
    }

    // MARK: - Music

    /// No-ops if the requested track is already the one playing, so a scene
    /// re-entering (a restart into a fresh GameScene) doesn't restart the
    /// battle music from the top mid-fight.
    func playMusic(_ track: Music) {
        guard currentMusic != track else { return }

        musicPlayer?.stop()
        guard let player = makePlayer(for: track.resource, volume: 0) else {
            print("⚠️ AudioController: missing music '\(track.resource.name).\(track.resource.ext)'.")
            return
        }

        player.numberOfLoops = -1 // loop forever
        player.play()
        // AVAudioPlayer ramps volume itself, so the fade needs no timer.
        player.setVolume(isMuted ? 0 : track.volume, fadeDuration: 0.8)

        musicPlayer = player
        currentMusic = track
    }

    func stopMusic(fadeOut: TimeInterval = 0.5) {
        guard let player = musicPlayer else { return }
        currentMusic = nil
        player.setVolume(0, fadeDuration: fadeOut)

        // The fade is the player's own; this just tears it down once the ramp
        // has finished. There's no SKNode here to hang an SKAction on, which
        // is the usual tool for a delay in this project.
        DispatchQueue.main.asyncAfter(deadline: .now() + fadeOut) { [weak player] in
            player?.stop()
        }
        musicPlayer = nil
    }

    // MARK: - Effects

    /// Round-robins through the effect's voices, preferring one that's idle.
    /// `delay` exists for the perfect-shot swish, which reads as a response
    /// to the gunshot rather than a layer on top of it.
    func play(_ sfx: SFX, delay: TimeInterval = 0) {
        guard !isMuted else { return }
        guard delay <= 0 else {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                self?.play(sfx)
            }
            return
        }

        guard let players = voices[sfx], !players.isEmpty else { return }

        let idle = players.first { !$0.isPlaying }
        let player: AVAudioPlayer
        if let idle {
            player = idle
        } else {
            // Everything is busy — steal the oldest slot and restart it.
            let index = (nextVoice[sfx] ?? 0) % players.count
            nextVoice[sfx] = index + 1
            player = players[index]
        }

        player.currentTime = 0
        player.volume = sfx.volume
        player.play()
    }
}
