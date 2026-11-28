import Foundation

public struct UpgradeSystem {
    public static let maxLevel = 15

    public static func cost(for kind: UpgradeKind, currentLevel: Int) -> Int {
        let lvl = max(1, currentLevel)
        let base: Double
        let growth: Double
        switch kind {
        case .startingSoldiers:
            base = 60
            growth = 1.42
        case .attackPower:
            base = 75
            growth = 1.44
        case .armorShield:
            base = 70
            growth = 1.40
        case .coinMultiplier:
            base = 90
            growth = 1.48
        }
        let raw = base * pow(growth, Double(lvl - 1))
        return Int((raw / 5.0).rounded()) * 5
    }

    public static func startingSoldiers(level: Int) -> Int {
        let lvl = max(1, min(maxLevel, level))
        return 1 + (lvl - 1) * 2
    }

    public static func attackMultiplier(level: Int) -> Double {
        let lvl = max(1, min(maxLevel, level))
        return 1.0 + Double(lvl - 1) * 0.14
    }

    public static func armorMitigation(level: Int) -> Double {
        let lvl = max(1, min(maxLevel, level))
        return min(0.55, Double(lvl - 1) * 0.035)
    }

    public static func coinMultiplier(level: Int) -> Double {
        let lvl = max(1, min(maxLevel, level))
        return 1.0 + Double(lvl - 1) * 0.18
    }

    public static func bonusDescription(for kind: UpgradeKind, level: Int) -> String {
        switch kind {
        case .startingSoldiers:
            return "\(startingSoldiers(level: level)) soldats"
        case .attackPower:
            return String(format: "+%d%% ATQ", Int(((attackMultiplier(level: level) - 1.0) * 100.0).rounded()))
        case .armorShield:
            return String(format: "-%d%% Pertes", Int((armorMitigation(level: level) * 100.0).rounded()))
        case .coinMultiplier:
            return String(format: "×%.2f Pièces", coinMultiplier(level: level))
        }
    }

    public static let skins: [SquadSkin] = [
        SquadSkin(
            id: "cyber_blue",
            name: "HLFx Cyber Bleu",
            cost: 0,
            primaryHex: "#1E88E5",
            secondaryHex: "#00E5FF",
            visorHex: "#0A192F",
            weaponHex: "#B2EBF2"
        ),
        SquadSkin(
            id: "neon_emerald",
            name: "Avant-Garde Émeraude",
            cost: 280,
            primaryHex: "#00C853",
            secondaryHex: "#69F0AE",
            visorHex: "#0B2418",
            weaponHex: "#B9F6CA"
        ),
        SquadSkin(
            id: "royal_gold",
            name: "Garde Royale Or",
            cost: 550,
            primaryHex: "#FFB300",
            secondaryHex: "#FFF176",
            visorHex: "#2A1B00",
            weaponHex: "#FFFFFF"
        ),
        SquadSkin(
            id: "plasma_violet",
            name: "Escadron Plasma",
            cost: 850,
            primaryHex: "#7C4DFF",
            secondaryHex: "#EA80FC",
            visorHex: "#180B33",
            weaponHex: "#E1BEE7"
        ),
        SquadSkin(
            id: "crimson_vanguard",
            name: "Légion Phénix",
            cost: 1200,
            primaryHex: "#FF5722",
            secondaryHex: "#FFD54F",
            visorHex: "#2B0C05",
            weaponHex: "#FFE082"
        )
    ]

    public static func skin(withID id: String) -> SquadSkin {
        skins.first(where: { $0.id == id }) ?? skins[0]
    }

    public static let achievements: [AchievementDefinition] = [
        AchievementDefinition(
            id: .firstVictory,
            title: "Première Victoire",
            description: "Terminer le niveau 1 avec succès",
            rewardCoins: 100,
            iconName: "flag.checkered"
        ),
        AchievementDefinition(
            id: .crowd100,
            title: "Centurion HLFx",
            description: "Atteindre une armée de 100 soldats en course",
            rewardCoins: 180,
            iconName: "person.3.sequence.fill"
        ),
        AchievementDefinition(
            id: .crowd250,
            title: "Marée Bleue",
            description: "Atteindre une armée de 250 soldats en course",
            rewardCoins: 350,
            iconName: "sparkles"
        ),
        AchievementDefinition(
            id: .slayFirstBoss,
            title: "Briseur de Titan",
            description: "Vaincre votre premier Boss de fin de niveau",
            rewardCoins: 250,
            iconName: "crown.fill"
        ),
        AchievementDefinition(
            id: .slay3Bosses,
            title: "Chasseur de Colosse",
            description: "Vaincre 3 Boss au total",
            rewardCoins: 500,
            iconName: "flame.fill"
        ),
        AchievementDefinition(
            id: .reachLevel10,
            title: "Vétéran",
            description: "Débloquer le niveau 10",
            rewardCoins: 400,
            iconName: "star.circle.fill"
        ),
        AchievementDefinition(
            id: .reachLevel20,
            title: "Maître HLFx",
            description: "Débloquer le niveau 20",
            rewardCoins: 800,
            iconName: "trophy.fill"
        ),
        AchievementDefinition(
            id: .collect1000Kills,
            title: "Conquérant",
            description: "Éliminer 1 000 ennemis au total",
            rewardCoins: 600,
            iconName: "burst.fill"
        )
    ]

    public static func achievementDefinition(for id: AchievementID) -> AchievementDefinition {
        achievements.first(where: { $0.id == id })!
    }
}
