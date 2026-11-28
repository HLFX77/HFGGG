import Foundation

public enum GateOperation: Equatable, Hashable, Codable {
    case add(Int)
    case multiply(Int)
    case subtract(Int)
    case divide(Int)

    public var isBeneficial: Bool {
        switch self {
        case .add(let value): return value >= 0
        case .multiply(let factor): return factor >= 1
        case .subtract, .divide: return false
        }
    }

    public var displayText: String {
        switch self {
        case .add(let value): return "+\(value)"
        case .multiply(let factor): return "×\(factor)"
        case .subtract(let value): return "-\(value)"
        case .divide(let divisor): return "÷\(max(1, divisor))"
        }
    }

    public func apply(to count: Int) -> Int {
        let clampedInput = max(0, count)
        let result: Int
        switch self {
        case .add(let value):
            result = clampedInput + value
        case .multiply(let factor):
            result = clampedInput * factor
        case .subtract(let value):
            result = clampedInput - value
        case .divide(let divisor):
            let safeDivisor = max(1, divisor)
            result = clampedInput / safeDivisor
        }
        return min(9999, max(0, result))
    }
}

public struct GatePairSpec: Identifiable, Equatable, Codable {
    public let id: Int
    public let z: Float
    public let left: GateOperation
    public let right: GateOperation
    public let movingSpeed: Float
    public let moveAmplitude: Float

    public init(
        id: Int,
        z: Float,
        left: GateOperation,
        right: GateOperation,
        movingSpeed: Float = 0,
        moveAmplitude: Float = 0
    ) {
        self.id = id
        self.z = z
        self.left = left
        self.right = right
        self.movingSpeed = movingSpeed
        self.moveAmplitude = moveAmplitude
    }
}

public enum ObstacleKind: String, Codable, CaseIterable {
    case spinningSaw
    case pendulumHammer
    case movingCrusher
    case spikeBarrel
    case narrowBridgeGap
}

public struct ObstacleSpec: Identifiable, Equatable, Codable {
    public let id: Int
    public let kind: ObstacleKind
    public let z: Float
    public let x: Float
    public let width: Float
    public let speed: Float
    public let phase: Float
    public let damagePerHit: Int

    public init(
        id: Int,
        kind: ObstacleKind,
        z: Float,
        x: Float,
        width: Float,
        speed: Float,
        phase: Float = 0,
        damagePerHit: Int = 1
    ) {
        self.id = id
        self.kind = kind
        self.z = z
        self.x = x
        self.width = width
        self.speed = speed
        self.phase = phase
        self.damagePerHit = damagePerHit
    }
}

public struct EnemyWaveSpec: Identifiable, Equatable, Codable {
    public let id: Int
    public let z: Float
    public let x: Float
    public let count: Int
    public let patrolAmplitude: Float
    public let powerMultiplier: Float

    public init(
        id: Int,
        z: Float,
        x: Float,
        count: Int,
        patrolAmplitude: Float = 0,
        powerMultiplier: Float = 1.0
    ) {
        self.id = id
        self.z = z
        self.x = x
        self.count = count
        self.patrolAmplitude = patrolAmplitude
        self.powerMultiplier = powerMultiplier
    }
}

public struct CoinRowSpec: Identifiable, Equatable, Codable {
    public let id: Int
    public let startZ: Float
    public let x: Float
    public let count: Int
    public let spacing: Float
    public let arcAmplitude: Float

    public init(
        id: Int,
        startZ: Float,
        x: Float,
        count: Int,
        spacing: Float = 2.2,
        arcAmplitude: Float = 0
    ) {
        self.id = id
        self.startZ = startZ
        self.x = x
        self.count = count
        self.spacing = spacing
        self.arcAmplitude = arcAmplitude
    }
}

public enum BossTheme: String, Codable, CaseIterable {
    case ironGolem
    case crimsonWarlord
    case cyberDreadnought
    case obsidianKing

    public var primaryHex: String {
        switch self {
        case .ironGolem: return "#6D7F99"
        case .crimsonWarlord: return "#E53935"
        case .cyberDreadnought: return "#7C4DFF"
        case .obsidianKing: return "#263238"
        }
    }

    public var accentHex: String {
        switch self {
        case .ironGolem: return "#FFB300"
        case .crimsonWarlord: return "#FFCA28"
        case .cyberDreadnought: return "#00E5FF"
        case .obsidianKing: return "#FF3D00"
        }
    }
}

public struct BossSpec: Equatable, Codable {
    public let theme: BossTheme
    public let name: String
    public let z: Float
    public let maxHP: Int
    public let attackInterval: Double
    public let slamRadius: Float
    public let slamSoldierKill: Int
    public let rewardCoins: Int

    public init(
        theme: BossTheme,
        name: String,
        z: Float,
        maxHP: Int,
        attackInterval: Double,
        slamRadius: Float,
        slamSoldierKill: Int,
        rewardCoins: Int
    ) {
        self.theme = theme
        self.name = name
        self.z = z
        self.maxHP = maxHP
        self.attackInterval = attackInterval
        self.slamRadius = slamRadius
        self.slamSoldierKill = slamSoldierKill
        self.rewardCoins = rewardCoins
    }
}

public enum LevelTheme: String, Codable, CaseIterable {
    case skyCyan
    case sunsetCanyon
    case emeraldCitadel
    case neonCyber
    case volcanoForge
    case royalGold

    public var displayName: String {
        switch self {
        case .skyCyan: return "Ciel Azur"
        case .sunsetCanyon: return "Canyon Solaire"
        case .emeraldCitadel: return "Citadelle Émeraude"
        case .neonCyber: return "Arène Cyber"
        case .volcanoForge: return "Forge Volcanique"
        case .royalGold: return "Bastion Royal"
        }
    }

    public var skyTopHex: String {
        switch self {
        case .skyCyan: return "#1565C0"
        case .sunsetCanyon: return "#6A1B9A"
        case .emeraldCitadel: return "#00695C"
        case .neonCyber: return "#0B102B"
        case .volcanoForge: return "#4E1212"
        case .royalGold: return "#1A237E"
        }
    }

    public var skyBottomHex: String {
        switch self {
        case .skyCyan: return "#81D4FA"
        case .sunsetCanyon: return "#FF8A65"
        case .emeraldCitadel: return "#80CBC4"
        case .neonCyber: return "#1B3B73"
        case .volcanoForge: return "#FF7043"
        case .royalGold: return "#FFD54F"
        }
    }

    public var railHex: String {
        switch self {
        case .skyCyan: return "#00B0FF"
        case .sunsetCanyon: return "#FF6D00"
        case .emeraldCitadel: return "#00E676"
        case .neonCyber: return "#00E5FF"
        case .volcanoForge: return "#FF3D00"
        case .royalGold: return "#FFC400"
        }
    }

    public var trackTintHex: String {
        switch self {
        case .skyCyan: return "#EFF5FF"
        case .sunsetCanyon: return "#FFF3E0"
        case .emeraldCitadel: return "#E8F8F5"
        case .neonCyber: return "#DCE8FF"
        case .volcanoForge: return "#FBE9E7"
        case .royalGold: return "#FFFDE7"
        }
    }
}

public struct LevelDefinition: Identifiable, Equatable, Codable {
    public var id: Int { number }
    public let number: Int
    public let title: String
    public let theme: LevelTheme
    public let length: Float
    public let trackHalfWidth: Float
    public let runSpeed: Float
    public let gates: [GatePairSpec]
    public let obstacles: [ObstacleSpec]
    public let enemyWaves: [EnemyWaveSpec]
    public let coinRows: [CoinRowSpec]
    public let boss: BossSpec?
    public let baseRewardCoins: Int
    public let hasFinishStaircase: Bool

    public var isBossLevel: Bool { boss != nil }

    public init(
        number: Int,
        title: String,
        theme: LevelTheme,
        length: Float,
        trackHalfWidth: Float = 4.6,
        runSpeed: Float,
        gates: [GatePairSpec],
        obstacles: [ObstacleSpec],
        enemyWaves: [EnemyWaveSpec],
        coinRows: [CoinRowSpec],
        boss: BossSpec?,
        baseRewardCoins: Int,
        hasFinishStaircase: Bool
    ) {
        self.number = number
        self.title = title
        self.theme = theme
        self.length = length
        self.trackHalfWidth = trackHalfWidth
        self.runSpeed = runSpeed
        self.gates = gates
        self.obstacles = obstacles
        self.enemyWaves = enemyWaves
        self.coinRows = coinRows
        self.boss = boss
        self.baseRewardCoins = baseRewardCoins
        self.hasFinishStaircase = hasFinishStaircase
    }
}

public struct SquadSkin: Identifiable, Equatable, Codable {
    public let id: String
    public let name: String
    public let cost: Int
    public let primaryHex: String
    public let secondaryHex: String
    public let visorHex: String
    public let weaponHex: String
}

public enum UpgradeKind: String, CaseIterable, Codable, Identifiable {
    case startingSoldiers
    case attackPower
    case armorShield
    case coinMultiplier

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .startingSoldiers: return "Armée de départ"
        case .attackPower: return "Force d'attaque"
        case .armorShield: return "Armure Tactique"
        case .coinMultiplier: return "Revenus Pièces"
        }
    }

    public var subtitle: String {
        switch self {
        case .startingSoldiers: return "Démarrez chaque niveau avec plus de soldats"
        case .attackPower: return "Augmente les dégâts contre ennemis et boss"
        case .armorShield: return "Réduit les pertes contre pièges et chocs"
        case .coinMultiplier: return "Multiplie toutes les pièces gagnées"
        }
    }

    public var symbolName: String {
        switch self {
        case .startingSoldiers: return "person.3.fill"
        case .attackPower: return "bolt.fill"
        case .armorShield: return "shield.lefthalf.filled"
        case .coinMultiplier: return "dollarsign.circle.fill"
        }
    }

    public var accentHex: String {
        switch self {
        case .startingSoldiers: return "#00B0FF"
        case .attackPower: return "#FF5252"
        case .armorShield: return "#00E676"
        case .coinMultiplier: return "#FFD740"
        }
    }
}

public enum AchievementID: String, CaseIterable, Codable, Identifiable {
    case firstVictory
    case crowd100
    case crowd250
    case slayFirstBoss
    case slay3Bosses
    case reachLevel10
    case reachLevel20
    case collect1000Kills

    public var id: String { rawValue }
}

public struct AchievementDefinition: Identifiable, Equatable {
    public let id: AchievementID
    public let title: String
    public let description: String
    public let rewardCoins: Int
    public let iconName: String
}

public struct PlayerProfile: Codable, Equatable {
    public var coins: Int
    public var highestUnlockedLevel: Int
    public var selectedLevel: Int
    public var upgradeLevels: [String: Int]
    public var unlockedSkins: [String]
    public var selectedSkinID: String
    public var claimedAchievements: [String]
    public var bestCrowdCount: Int
    public var totalEnemiesDefeated: Int
    public var totalBossesDefeated: Int
    public var levelsCompleted: Int
    public var lastDailyClaimDay: String?
    public var dailyStreak: Int
    public var soundEnabled: Bool
    public var musicEnabled: Bool
    public var hapticsEnabled: Bool
    public var highFrameRateEnabled: Bool
    public var highQualityGraphics: Bool

    public static let `default` = PlayerProfile(
        coins: 120,
        highestUnlockedLevel: 1,
        selectedLevel: 1,
        upgradeLevels: [
            UpgradeKind.startingSoldiers.rawValue: 1,
            UpgradeKind.attackPower.rawValue: 1,
            UpgradeKind.armorShield.rawValue: 1,
            UpgradeKind.coinMultiplier.rawValue: 1
        ],
        unlockedSkins: ["cyber_blue"],
        selectedSkinID: "cyber_blue",
        claimedAchievements: [],
        bestCrowdCount: 1,
        totalEnemiesDefeated: 0,
        totalBossesDefeated: 0,
        levelsCompleted: 0,
        lastDailyClaimDay: nil,
        dailyStreak: 0,
        soundEnabled: true,
        musicEnabled: true,
        hapticsEnabled: true,
        highFrameRateEnabled: true,
        highQualityGraphics: true
    )

    public func level(for kind: UpgradeKind) -> Int {
        max(1, upgradeLevels[kind.rawValue] ?? 1)
    }
}

public struct RunResult: Equatable {
    public let levelNumber: Int
    public let victory: Bool
    public let survivingSoldiers: Int
    public let enemiesDefeated: Int
    public let bossDefeated: Bool
    public let coinsCollectedInRun: Int
    public let finishMultiplier: Double
    public let totalCoinsEarned: Int
    public let stars: Int
    public let milestoneChestCoins: Int
    public let newlyUnlockedAchievements: [AchievementID]

    public init(
        levelNumber: Int,
        victory: Bool,
        survivingSoldiers: Int,
        enemiesDefeated: Int,
        bossDefeated: Bool,
        coinsCollectedInRun: Int,
        finishMultiplier: Double,
        totalCoinsEarned: Int,
        stars: Int,
        milestoneChestCoins: Int,
        newlyUnlockedAchievements: [AchievementID]
    ) {
        self.levelNumber = levelNumber
        self.victory = victory
        self.survivingSoldiers = survivingSoldiers
        self.enemiesDefeated = enemiesDefeated
        self.bossDefeated = bossDefeated
        self.coinsCollectedInRun = coinsCollectedInRun
        self.finishMultiplier = finishMultiplier
        self.totalCoinsEarned = totalCoinsEarned
        self.stars = stars
        self.milestoneChestCoins = milestoneChestCoins
        self.newlyUnlockedAchievements = newlyUnlockedAchievements
    }
}
