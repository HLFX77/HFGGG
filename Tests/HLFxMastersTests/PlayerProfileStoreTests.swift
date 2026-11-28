import XCTest
@testable import HLFxMasters

final class PlayerProfileStoreTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suiteName: String!

    override func setUp() {
        super.setUp()
        suiteName = "com.hlfx.masters.tests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        super.tearDown()
    }

    func testUpgradePurchaseDeductsCoinsAndPersists() {
        let store = PlayerProfileStore(defaults: defaults, storageKey: "profile")
        let initialCoins = store.profile.coins
        let cost = UpgradeSystem.cost(for: .startingSoldiers, currentLevel: 1)

        XCTAssertTrue(store.buyUpgrade(.startingSoldiers))
        XCTAssertEqual(store.profile.coins, initialCoins - cost)
        XCTAssertEqual(store.profile.level(for: .startingSoldiers), 2)

        let reloaded = PlayerProfileStore(defaults: defaults, storageKey: "profile")
        XCTAssertEqual(reloaded.profile.level(for: .startingSoldiers), 2)
    }

    func testRunCompletionUnlocksNextLevelAndAchievements() {
        let store = PlayerProfileStore(defaults: defaults, storageKey: "profile")
        let result = store.recordRunCompletion(
            levelNumber: 1,
            victory: true,
            peakCrowdCount: 120,
            survivingSoldiers: 45,
            enemiesDefeated: 28,
            bossDefeated: false,
            coinsCollectedInRun: 40
        )

        XCTAssertTrue(result.victory)
        XCTAssertGreaterThan(result.totalCoinsEarned, 40)
        XCTAssertEqual(store.profile.highestUnlockedLevel, 2)
        XCTAssertTrue(result.newlyUnlockedAchievements.contains(.firstVictory))
        XCTAssertTrue(result.newlyUnlockedAchievements.contains(.crowd100))
    }

    func testDailyBonusCanOnlyBeClaimedOncePerDay() {
        let store = PlayerProfileStore(defaults: defaults, storageKey: "profile")
        let now = Date()
        XCTAssertTrue(store.canClaimDailyBonus(now: now))
        let firstReward = store.claimDailyBonus(now: now)
        XCTAssertGreaterThan(firstReward, 0)
        XCTAssertFalse(store.canClaimDailyBonus(now: now))
        XCTAssertEqual(store.claimDailyBonus(now: now), 0)
    }
}
