import Foundation

public struct LevelCatalog {
    public static let curatedCount = 20

    public static func level(number: Int) -> LevelDefinition {
        let lvl = max(1, number)
        return buildLevel(number: lvl)
    }

    public static func allCuratedLevels() -> [LevelDefinition] {
        (1...curatedCount).map { buildLevel(number: $0) }
    }

    private static func buildLevel(number: Int) -> LevelDefinition {
        let themeIndex = (number - 1) % LevelTheme.allCases.count
        let theme = LevelTheme.allCases[themeIndex]
        let isBossLevel = (number % 3 == 0) || (number == 20) || (number > 20 && number % 4 == 0)

        let speed = min(17.5, 9.6 + Float(number - 1) * 0.34)
        let segmentCount = min(8, 4 + (number - 1) / 3)
        let segmentSpacing: Float = 26.0
        let totalLength = Float(segmentCount) * segmentSpacing + (isBossLevel ? 44.0 : 34.0)

        var gates: [GatePairSpec] = []
        var obstacles: [ObstacleSpec] = []
        var waves: [EnemyWaveSpec] = []
        var coins: [CoinRowSpec] = []

        var gateID = 1
        var obsID = 1
        var waveID = 1
        var coinID = 1

        // Deterministic seeded variation per level
        var seed = UInt64(bitPattern: Int64(number)) &* 2654435761
        func nextRand() -> Double {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return Double((seed >> 33) & 0xFFFF) / 65536.0
        }

        for seg in 0..<segmentCount {
            let baseZ = Float(seg) * segmentSpacing + 16.0
            let difficultyFactor = Double(number) + Double(seg) * 0.6

            // 1. Gate pair at start of segment
            let leftIsBest = nextRand() > 0.45
            let goodPair = makeGatePair(level: number, segment: seg, leftIsBest: leftIsBest, rand: nextRand())
            let moveSpeed: Float = (number >= 6 && seg % 2 == 1) ? min(2.6, 1.1 + Float(number) * 0.08) : 0
            gates.append(
                GatePairSpec(
                    id: gateID,
                    z: baseZ,
                    left: goodPair.0,
                    right: goodPair.1,
                    movingSpeed: moveSpeed,
                    moveAmplitude: moveSpeed > 0 ? 1.15 : 0
                )
            )
            gateID += 1

            // 2. Coin row enticing player across lanes
            let coinLane = Float((nextRand() - 0.5) * 5.2)
            coins.append(
                CoinRowSpec(
                    id: coinID,
                    startZ: baseZ + 4.5,
                    x: coinLane,
                    count: 4 + (number > 8 ? 1 : 0),
                    spacing: 2.0,
                    arcAmplitude: seg % 2 == 0 ? 0.0 : 0.85
                )
            )
            coinID += 1

            // 3. Obstacle zone mid-segment
            let obsZ = baseZ + 12.0
            let obstacle = makeObstacle(
                id: obsID,
                level: number,
                segment: seg,
                z: obsZ,
                rand: nextRand()
            )
            obstacles.append(obstacle)
            obsID += 1

            if number >= 5 && seg % 2 == 1 {
                let extraKind: ObstacleKind = (seg % 3 == 0) ? .spikeBarrel : .spinningSaw
                obstacles.append(
                    ObstacleSpec(
                        id: obsID,
                        kind: extraKind,
                        z: obsZ + 4.5,
                        x: obstacle.x >= 0 ? -2.1 : 2.1,
                        width: 1.8,
                        speed: min(4.2, 2.0 + Float(number) * 0.10),
                        phase: Float(seg) * 1.4,
                        damagePerHit: extraKind == .spikeBarrel ? 3 : 2
                    )
                )
                obsID += 1
            }

            // 4. Enemy wave guarding end of segment (every segment on higher levels, alternating early)
            if seg > 0 || number >= 3 {
                let waveCount = max(4, Int((4.0 + difficultyFactor * 2.1).rounded()))
                let patrol: Float = number >= 4 ? (seg % 2 == 0 ? 1.4 : -1.4) : 0
                let xPos: Float = number >= 2 ? Float((nextRand() - 0.5) * 3.4) : 0
                waves.append(
                    EnemyWaveSpec(
                        id: waveID,
                        z: baseZ + 20.0,
                        x: xPos,
                        count: waveCount,
                        patrolAmplitude: abs(patrol),
                        powerMultiplier: 1.0 + Float(max(0, number - 10)) * 0.03
                    )
                )
                waveID += 1
            }
        }

        // Boss Arena at end of designated levels
        let bossSpec: BossSpec?
        if isBossLevel {
            let bossThemes = BossTheme.allCases
            let bTheme = bossThemes[(number / 3) % bossThemes.count]
            let bossNames: [BossTheme: String] = [
                .ironGolem: "Goliath d'Acier",
                .crimsonWarlord: "Seigneur Écarlate",
                .cyberDreadnought: "Dreadnought Cyber",
                .obsidianKing: "Roi d'Obsidienne"
            ]
            let bossZ = totalLength - 18.0
            let bossHP = 38 + number * 14
            let slamKill = max(3, min(14, 2 + number / 2))
            bossSpec = BossSpec(
                theme: bTheme,
                name: bossNames[bTheme] ?? "Titan HLFx",
                z: bossZ,
                maxHP: bossHP,
                attackInterval: max(1.45, 2.7 - Double(number) * 0.05),
                slamRadius: 2.8,
                slamSoldierKill: slamKill,
                rewardCoins: 140 + number * 25
            )
        } else {
            bossSpec = nil
        }

        let titles = [
            "Premier Assaut", "Pont des Multiplicateurs", "Citadelle de Fer",
            "Passage Éclair", "Sprint Solaire", "Trône Écarlate",
            "Vague d'Émeraude", "Lames Rotatives", "Cœur du Réacteur",
            "Assaut Cyber", "Marteaux du Chaos", "Donjon d'Obsidienne",
            "Marée Infinie", "Canyon de Feu", "Titan Suprême",
            "Bastion d'Or", "Épreuve Double", "Colosse Royal",
            "Ligne Critique", "Couronne HLFx"
        ]
        let title = number <= titles.count ? titles[number - 1] : "Secteur Infini \(number)"

        return LevelDefinition(
            number: number,
            title: title,
            theme: theme,
            length: totalLength,
            trackHalfWidth: 4.6,
            runSpeed: speed,
            gates: gates,
            obstacles: obstacles,
            enemyWaves: waves,
            coinRows: coins,
            boss: bossSpec,
            baseRewardCoins: 65 + number * 15,
            hasFinishStaircase: !isBossLevel
        )
    }

    private static func makeGatePair(
        level: Int,
        segment: Int,
        leftIsBest: Bool,
        rand: Double
    ) -> (GateOperation, GateOperation) {
        let tier = 1 + level / 4
        let bestOp: GateOperation
        let altOp: GateOperation

        if segment == 0 {
            // Opening gate always grows your army reliably
            let bigAdd = 8 + tier * 4 + (rand > 0.5 ? 4 : 0)
            let mult = level >= 4 ? (rand > 0.65 ? 3 : 2) : 2
            bestOp = rand > 0.45 ? .multiply(mult) : .add(bigAdd)
            altOp = .add(max(4, bigAdd / 2))
        } else if segment % 2 == 1 && level >= 2 {
            // Choice between solid addition/multiplier vs negative penalty
            let mult = (level >= 7 && rand > 0.6) ? 3 : 2
            let addVal = 10 + tier * 5
            bestOp = rand > 0.5 ? .multiply(mult) : .add(addVal)
            if rand > 0.55 {
                altOp = .subtract(4 + tier * 3)
            } else if level >= 5 {
                altOp = .divide(2)
            } else {
                altOp = .add(4 + tier)
            }
        } else {
            // Strategic trade-off: +20 vs x2
            let addVal = 12 + tier * 6
            let mult = (level >= 10 && rand > 0.7) ? 3 : 2
            bestOp = .multiply(mult)
            altOp = .add(addVal)
        }

        return leftIsBest ? (bestOp, altOp) : (altOp, bestOp)
    }

    private static func makeObstacle(
        id: Int,
        level: Int,
        segment: Int,
        z: Float,
        rand: Double
    ) -> ObstacleSpec {
        let available: [ObstacleKind]
        switch level {
        case 1:
            available = [.spinningSaw, .spikeBarrel]
        case 2...3:
            available = [.spinningSaw, .pendulumHammer, .spikeBarrel]
        default:
            available = [.spinningSaw, .pendulumHammer, .movingCrusher, .spikeBarrel, .narrowBridgeGap]
        }
        let kind = available[(segment + level + Int(rand * 10)) % available.count]
        let x: Float
        switch kind {
        case .pendulumHammer, .movingCrusher, .narrowBridgeGap:
            x = 0
        default:
            x = Float((rand - 0.5) * 4.8)
        }
        let speed = min(4.6, 1.8 + Float(level) * 0.11)
        let width: Float = (kind == .movingCrusher) ? 2.8 : (kind == .narrowBridgeGap ? 2.4 : 2.1)
        return ObstacleSpec(
            id: id,
            kind: kind,
            z: z,
            x: x,
            width: width,
            speed: speed,
            phase: Float(segment) * 0.9,
            damagePerHit: max(2, 1 + level / 4)
        )
    }
}
