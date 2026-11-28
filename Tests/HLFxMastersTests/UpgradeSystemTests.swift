import XCTest
@testable import HLFxMasters

final class UpgradeSystemTests: XCTestCase {
    func testUpgradeCostIncreasesMonotonically() {
        for kind in UpgradeKind.allCases {
            var prev = 0
            for lvl in 1..<UpgradeSystem.maxLevel {
                let cost = UpgradeSystem.cost(for: kind, currentLevel: lvl)
                XCTAssertGreaterThan(cost, prev)
                prev = cost
            }
        }
    }

    func testUpgradeScalingValues() {
        XCTAssertEqual(UpgradeSystem.startingSoldiers(level: 1), 1)
        XCTAssertGreaterThan(UpgradeSystem.startingSoldiers(level: 5), 5)
        XCTAssertGreaterThan(UpgradeSystem.attackMultiplier(level: 4), 1.0)
        XCTAssertLessThanOrEqual(UpgradeSystem.armorMitigation(level: 15), 0.55)
        XCTAssertGreaterThan(UpgradeSystem.coinMultiplier(level: 6), 1.5)
    }

    func testSkinsAndAchievementsCatalogIntegrity() {
        XCTAssertFalse(UpgradeSystem.skins.isEmpty)
        XCTAssertEqual(UpgradeSystem.skins.first?.cost, 0)
        XCTAssertEqual(UpgradeSystem.achievements.count, AchievementID.allCases.count)
    }
}
