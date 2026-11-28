import XCTest
@testable import HLFxMasters

final class LevelCatalogTests: XCTestCase {
    func testCuratedLevelsArePopulatedAndProgressivelyScaled() {
        let levels = LevelCatalog.allCuratedLevels()
        XCTAssertEqual(levels.count, 20)

        for lvl in levels {
            XCTAssertFalse(lvl.gates.isEmpty, "Level \(lvl.number) must contain gates")
            XCTAssertFalse(lvl.obstacles.isEmpty, "Level \(lvl.number) must contain obstacles")
            XCTAssertGreaterThan(lvl.length, 80)
            XCTAssertGreaterThan(lvl.runSpeed, 9.0)
        }

        XCTAssertLessThan(levels[0].runSpeed, levels[19].runSpeed)
        XCTAssertLessThan(levels[0].length, levels[19].length)
    }

    func testBossPlacementMatchesMilestoneLevels() {
        let bossLevels = [3, 6, 9, 12, 15, 18, 20]
        for num in 1...20 {
            let level = LevelCatalog.level(number: num)
            if bossLevels.contains(num) {
                XCTAssertTrue(level.isBossLevel, "Level \(num) should have a boss")
                XCTAssertNotNil(level.boss)
                XCTAssertFalse(level.hasFinishStaircase)
            } else {
                XCTAssertFalse(level.isBossLevel, "Level \(num) should not have a boss")
                XCTAssertNil(level.boss)
                XCTAssertTrue(level.hasFinishStaircase)
            }
        }
    }

    func testEndlessLevelGenerationBeyondCuratedCount() {
        let level25 = LevelCatalog.level(number: 25)
        XCTAssertEqual(level25.number, 25)
        XCTAssertFalse(level25.gates.isEmpty)
        XCTAssertFalse(level25.enemyWaves.isEmpty)
    }
}
