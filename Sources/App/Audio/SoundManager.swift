import AVFoundation
import Foundation

enum SFXKind: String, CaseIterable {
    case buttonTap = "button_tap"
    case coinPickup = "coin_pickup"
    case gateGood = "gate_good"
    case gateBad = "gate_bad"
    case hitClash = "hit_clash"
    case soldierPop = "soldier_pop"
    case bossSlam = "boss_slam"
    case upgradeBuy = "upgrade_buy"
    case victoryFanfare = "victory_fanfare"
    case defeatSting = "defeat_sting"
}

final class SoundManager {
    static let shared = SoundManager()

    private var sfxPools: [SFXKind: [AVAudioPlayer]] = [:]
    private var sfxIndex: [SFXKind: Int] = [:]
    private var bgmPlayer: AVAudioPlayer?

    var soundEnabled: Bool = true
    var musicEnabled: Bool = true {
        didSet {
            if musicEnabled {
                startBGMIfNeeded()
            } else {
                bgmPlayer?.pause()
            }
        }
    }

    private init() {
        configureAudioSession()
        preloadAll()
    }

    private func configureAudioSession() {
        #if os(iOS)
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
        #endif
    }

    private func resourceURL(name: String, ext: String, subdirectory: String) -> URL? {
        if let url = Bundle.main.url(forResource: name, withExtension: ext, subdirectory: subdirectory) {
            return url
        }
        return Bundle.main.url(forResource: name, withExtension: ext)
    }

    private func preloadAll() {
        for kind in SFXKind.allCases {
            guard let url = resourceURL(name: kind.rawValue, ext: "wav", subdirectory: "Audio") else {
                continue
            }
            let voices = (kind == .coinPickup || kind == .hitClash || kind == .soldierPop) ? 4 : 2
            var pool: [AVAudioPlayer] = []
            for _ in 0..<voices {
                if let player = try? AVAudioPlayer(contentsOf: url) {
                    player.prepareToPlay()
                    pool.append(player)
                }
            }
            sfxPools[kind] = pool
            sfxIndex[kind] = 0
        }

        if let bgmURL = resourceURL(name: "bgm_loop", ext: "wav", subdirectory: "Audio"),
           let player = try? AVAudioPlayer(contentsOf: bgmURL) {
            player.numberOfLoops = -1
            player.volume = 0.28
            player.prepareToPlay()
            bgmPlayer = player
        }
    }

    func startBGMIfNeeded() {
        guard musicEnabled, let player = bgmPlayer, !player.isPlaying else { return }
        player.play()
    }

    func setBGMGameplayIntensity(_ inGame: Bool) {
        bgmPlayer?.volume = inGame ? 0.34 : 0.22
    }

    func play(_ kind: SFXKind, volume: Float = 0.85) {
        guard soundEnabled, let pool = sfxPools[kind], !pool.isEmpty else { return }
        let idx = sfxIndex[kind] ?? 0
        let player = pool[idx % pool.count]
        sfxIndex[kind] = (idx + 1) % pool.count
        player.currentTime = 0
        player.volume = volume
        player.play()
    }
}
