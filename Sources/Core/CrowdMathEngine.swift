import Foundation

public struct CrowdMathEngine {
    public static let goldenAngle: Float = 2.39996323 // ~137.508 degrees in radians

    public static func applyGate(_ operation: GateOperation, to currentCount: Int) -> Int {
        operation.apply(to: currentCount)
    }

    public static func phyllotaxisOffset(index: Int, spacing: Float = 0.44) -> (x: Float, z: Float) {
        if index <= 0 {
            return (0, 0)
        }
        let radius = spacing * sqrt(Float(index))
        let angle = Float(index) * goldenAngle
        return (radius * cos(angle), radius * sin(angle))
    }

    public static func crowdRadius(for count: Int, spacing: Float = 0.44) -> Float {
        guard count > 1 else { return 0.35 }
        return min(3.2, spacing * sqrt(Float(count)) + 0.32)
    }

    public static func computeVisualUnitCount(logicalCount: Int, highQuality: Bool) -> Int {
        guard logicalCount > 0 else { return 0 }
        let cap = highQuality ? 120 : 72
        return min(logicalCount, cap)
    }

    public static func combatAttrition(
        playerCount: Int,
        enemyCount: Int,
        playerAttackMultiplier: Double,
        playerArmorMitigation: Double,
        enemyPowerMultiplier: Double
    ) -> (survivingPlayers: Int, remainingEnemies: Int, enemiesDefeated: Int) {
        guard playerCount > 0 else {
            return (0, max(0, enemyCount), 0)
        }
        guard enemyCount > 0 else {
            return (playerCount, 0, 0)
        }

        let effectivePlayerPool = Double(playerCount) * max(1.0, playerAttackMultiplier) * (1.0 + max(0.0, playerArmorMitigation))
        let effectiveEnemyPool = Double(enemyCount) * max(0.5, enemyPowerMultiplier)

        if effectivePlayerPool >= effectiveEnemyPool {
            let ratioRemaining = (effectivePlayerPool - effectiveEnemyPool) / effectivePlayerPool
            let survivors = max(1, Int(ceil(Double(playerCount) * ratioRemaining)))
            return (min(playerCount, survivors), 0, enemyCount)
        } else {
            let ratioEnemyRemaining = (effectiveEnemyPool - effectivePlayerPool) / effectiveEnemyPool
            let remEnemies = max(1, Int(ceil(Double(enemyCount) * ratioEnemyRemaining)))
            let defeated = max(0, enemyCount - remEnemies)
            return (0, remEnemies, defeated)
        }
    }

    public static func finishBonusMultiplier(survivingSoldiers: Int) -> Double {
        switch survivingSoldiers {
        case 0: return 1.0
        case 1...14: return 1.2
        case 15...29: return 1.5
        case 30...59: return 2.0
        case 60...99: return 2.5
        case 100...159: return 3.0
        default: return 4.0
        }
    }

    public static func computeStars(survivingSoldiers: Int, levelNumber: Int, bossDefeated: Bool) -> Int {
        guard survivingSoldiers > 0 else { return 0 }
        if bossDefeated {
            if survivingSoldiers >= 25 { return 3 }
            if survivingSoldiers >= 10 { return 2 }
            return 1
        }
        let target3 = 18 + min(80, levelNumber * 3)
        let target2 = max(6, target3 / 2)
        if survivingSoldiers >= target3 { return 3 }
        if survivingSoldiers >= target2 { return 2 }
        return 1
    }
}
