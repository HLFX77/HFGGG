import XCTest
@testable import HLFxMasters

final class CrowdMathEngineTests: XCTestCase {
    func testGateOperationsApplyAndClamp() {
        XCTAssertEqual(CrowdMathEngine.applyGate(.add(20), to: 10), 30)
        XCTAssertEqual(CrowdMathEngine.applyGate(.multiply(3), to: 15), 45)
        XCTAssertEqual(CrowdMathEngine.applyGate(.subtract(50), to: 12), 0)
        XCTAssertEqual(CrowdMathEngine.applyGate(.divide(2), to: 21), 10)
        XCTAssertEqual(CrowdMathEngine.applyGate(.multiply(10), to: 2000), 9999)
    }

    func testPhyllotaxisOriginAndSpacing() {
        let first = CrowdMathEngine.phyllotaxisOffset(index: 0)
        XCTAssertEqual(first.x, 0, accuracy: 0.0001)
        XCTAssertEqual(first.z, 0, accuracy: 0.0001)

        let second = CrowdMathEngine.phyllotaxisOffset(index: 1, spacing: 0.5)
        let tenth = CrowdMathEngine.phyllotaxisOffset(index: 10, spacing: 0.5)
        let r2 = hypot(second.x, second.z)
        let r10 = hypot(tenth.x, tenth.z)
        XCTAssertGreaterThan(r10, r2)
    }

    func testCombatAttritionWithUpgrades() {
        let baseOutcome = CrowdMathEngine.combatAttrition(
            playerCount: 30,
            enemyCount: 20,
            playerAttackMultiplier: 1.0,
            playerArmorMitigation: 0.0,
            enemyPowerMultiplier: 1.0
        )
        XCTAssertEqual(baseOutcome.remainingEnemies, 0)
        XCTAssertEqual(baseOutcome.survivingPlayers, 10)

        let upgradedOutcome = CrowdMathEngine.combatAttrition(
            playerCount: 30,
            enemyCount: 20,
            playerAttackMultiplier: 1.5,
            playerArmorMitigation: 0.2,
            enemyPowerMultiplier: 1.0
        )
        XCTAssertGreaterThan(upgradedOutcome.survivingPlayers, baseOutcome.survivingPlayers)
    }

    func testVisualCapRespectsQualitySetting() {
        XCTAssertEqual(CrowdMathEngine.computeVisualUnitCount(logicalCount: 300, highQuality: true), 120)
        XCTAssertEqual(CrowdMathEngine.computeVisualUnitCount(logicalCount: 300, highQuality: false), 72)
        XCTAssertEqual(CrowdMathEngine.computeVisualUnitCount(logicalCount: 15, highQuality: true), 15)
    }
}
