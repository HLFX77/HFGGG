import Combine
import Foundation

public final class PlayerProfileStore: ObservableObject {
    @Published public private(set) var profile: PlayerProfile

    private let defaults: UserDefaults
    private let storageKey: String

    public init(defaults: UserDefaults = .standard, storageKey: String = "com.hlfx.masters.profile.v1") {
        self.defaults = defaults
        self.storageKey = storageKey
        if let data = defaults.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode(PlayerProfile.self, from: data) {
            self.profile = decoded
        } else {
            self.profile = .default
        }
    }

    public func save() {
        if let encoded = try? JSONEncoder().encode(profile) {
            defaults.set(encoded, forKey: storageKey)
        }
    }

    @discardableResult
    public func buyUpgrade(_ kind: UpgradeKind) -> Bool {
        let currentLevel = profile.level(for: kind)
        guard currentLevel < UpgradeSystem.maxLevel else { return false }
        let cost = UpgradeSystem.cost(for: kind, currentLevel: currentLevel)
        guard profile.coins >= cost else { return false }

        profile.coins -= cost
        profile.upgradeLevels[kind.rawValue] = currentLevel + 1
        save()
        return true
    }

    @discardableResult
    public func buyOrSelectSkin(_ skinID: String) -> Bool {
        let skin = UpgradeSystem.skin(withID: skinID)
        if profile.unlockedSkins.contains(skin.id) {
            profile.selectedSkinID = skin.id
            save()
            return true
        }
        guard profile.coins >= skin.cost else { return false }
        profile.coins -= skin.cost
        profile.unlockedSkins.append(skin.id)
        profile.selectedSkinID = skin.id
        save()
        return true
    }

    public func selectLevel(_ levelNumber: Int) {
        let clamped = max(1, min(profile.highestUnlockedLevel, levelNumber))
        profile.selectedLevel = clamped
        save()
    }

    public func canClaimDailyBonus(now: Date = Date()) -> Bool {
        let key = Self.dayKey(for: now)
        return profile.lastDailyClaimDay != key
    }

    @discardableResult
    public func claimDailyBonus(now: Date = Date()) -> Int {
        let key = Self.dayKey(for: now)
        guard profile.lastDailyClaimDay != key else { return 0 }

        let nextStreak: Int
        if let prevKey = profile.lastDailyClaimDay,
           let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: now),
           Self.dayKey(for: yesterday) == prevKey {
            nextStreak = min(7, profile.dailyStreak + 1)
        } else {
            nextStreak = 1
        }

        let reward = 100 + (nextStreak - 1) * 50
        profile.coins += reward
        profile.lastDailyClaimDay = key
        profile.dailyStreak = nextStreak
        save()
        return reward
    }

    public func recordRunCompletion(
        levelNumber: Int,
        victory: Bool,
        peakCrowdCount: Int,
        survivingSoldiers: Int,
        enemiesDefeated: Int,
        bossDefeated: Bool,
        coinsCollectedInRun: Int
    ) -> RunResult {
        profile.bestCrowdCount = max(profile.bestCrowdCount, peakCrowdCount)
        profile.totalEnemiesDefeated += max(0, enemiesDefeated)
        if bossDefeated {
            profile.totalBossesDefeated += 1
        }

        let levelDef = LevelCatalog.level(number: levelNumber)
        let incomeMult = UpgradeSystem.coinMultiplier(level: profile.level(for: .coinMultiplier))
        let finishMult = victory ? CrowdMathEngine.finishBonusMultiplier(survivingSoldiers: survivingSoldiers) : 1.0

        let totalEarned: Int
        var milestoneChest = 0
        if victory {
            let base = Double(levelDef.baseRewardCoins + coinsCollectedInRun + (bossDefeated ? (levelDef.boss?.rewardCoins ?? 0) : 0))
            totalEarned = max(15, Int((base * finishMult * incomeMult).rounded()))
            profile.levelsCompleted += 1
            if levelNumber >= profile.highestUnlockedLevel {
                profile.highestUnlockedLevel = levelNumber + 1
                if levelNumber % 5 == 0 {
                    milestoneChest = 150 + levelNumber * 15
                }
            }
            profile.selectedLevel = levelNumber + 1
        } else {
            // Consolation coins gathered during run
            totalEarned = max(0, Int((Double(coinsCollectedInRun) * incomeMult).rounded()))
        }

        profile.coins += totalEarned + milestoneChest

        var newlyUnlocked: [AchievementID] = []
        func tryUnlock(_ id: AchievementID, condition: Bool) {
            guard condition, !profile.claimedAchievements.contains(id.rawValue) else { return }
            profile.claimedAchievements.append(id.rawValue)
            let bonus = UpgradeSystem.achievementDefinition(for: id).rewardCoins
            profile.coins += bonus
            newlyUnlocked.append(id)
        }

        tryUnlock(.firstVictory, condition: victory && levelNumber >= 1)
        tryUnlock(.crowd100, condition: profile.bestCrowdCount >= 100)
        tryUnlock(.crowd250, condition: profile.bestCrowdCount >= 250)
        tryUnlock(.slayFirstBoss, condition: profile.totalBossesDefeated >= 1)
        tryUnlock(.slay3Bosses, condition: profile.totalBossesDefeated >= 3)
        tryUnlock(.reachLevel10, condition: profile.highestUnlockedLevel >= 10)
        tryUnlock(.reachLevel20, condition: profile.highestUnlockedLevel >= 20)
        tryUnlock(.collect1000Kills, condition: profile.totalEnemiesDefeated >= 1000)

        save()

        let stars = victory
            ? CrowdMathEngine.computeStars(
                survivingSoldiers: survivingSoldiers,
                levelNumber: levelNumber,
                bossDefeated: bossDefeated
            )
            : 0

        return RunResult(
            levelNumber: levelNumber,
            victory: victory,
            survivingSoldiers: survivingSoldiers,
            enemiesDefeated: enemiesDefeated,
            bossDefeated: bossDefeated,
            coinsCollectedInRun: coinsCollectedInRun,
            finishMultiplier: finishMult,
            totalCoinsEarned: totalEarned,
            stars: stars,
            milestoneChestCoins: milestoneChest,
            newlyUnlockedAchievements: newlyUnlocked
        )
    }

    public func updateSettings(
        soundEnabled: Bool? = nil,
        musicEnabled: Bool? = nil,
        hapticsEnabled: Bool? = nil,
        highFrameRateEnabled: Bool? = nil,
        highQualityGraphics: Bool? = nil
    ) {
        if let v = soundEnabled { profile.soundEnabled = v }
        if let v = musicEnabled { profile.musicEnabled = v }
        if let v = hapticsEnabled { profile.hapticsEnabled = v }
        if let v = highFrameRateEnabled { profile.highFrameRateEnabled = v }
        if let v = highQualityGraphics { profile.highQualityGraphics = v }
        save()
    }

    public func resetProgress() {
        profile = .default
        save()
    }

    private static func dayKey(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}
