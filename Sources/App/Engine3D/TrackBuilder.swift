import SceneKit
import UIKit

final class GatePairRuntime {
    let spec: GatePairSpec
    let pairNode: SCNNode
    let leftPanelNode: SCNNode
    let rightPanelNode: SCNNode
    var triggered: Bool = false
    var currentOffsetX: Float = 0

    init(spec: GatePairSpec, pairNode: SCNNode, leftPanelNode: SCNNode, rightPanelNode: SCNNode) {
        self.spec = spec
        self.pairNode = pairNode
        self.leftPanelNode = leftPanelNode
        self.rightPanelNode = rightPanelNode
    }
}

final class ObstacleRuntime {
    let spec: ObstacleSpec
    let rootNode: SCNNode
    let hazardNode: SCNNode
    var currentWorldX: Float
    var hitCooldown: Float = 0

    init(spec: ObstacleSpec, rootNode: SCNNode, hazardNode: SCNNode) {
        self.spec = spec
        self.rootNode = rootNode
        self.hazardNode = hazardNode
        self.currentWorldX = spec.x
    }
}

final class CoinRuntime {
    let id: Int
    let node: SCNNode
    let x: Float
    let z: Float
    var collected: Bool = false

    init(id: Int, node: SCNNode, x: Float, z: Float) {
        self.id = id
        self.node = node
        self.x = x
        self.z = z
    }
}

final class EnemyWaveRuntime {
    let spec: EnemyWaveSpec
    let rootNode: SCNNode
    var units: [CrowdUnitNode]
    var logicalCount: Int
    var currentX: Float
    var defeated: Bool = false
    let badgePlane: SCNNode

    init(
        spec: EnemyWaveSpec,
        rootNode: SCNNode,
        units: [CrowdUnitNode],
        badgePlane: SCNNode
    ) {
        self.spec = spec
        self.rootNode = rootNode
        self.units = units
        self.logicalCount = spec.count
        self.currentX = spec.x
        self.badgePlane = badgePlane
    }

    func updateBadge() {
        if logicalCount <= 0 {
            badgePlane.isHidden = true
            return
        }
        badgePlane.isHidden = false
        let img = MaterialLibrary.shared.counterBadgeImage(
            count: logicalCount,
            backgroundColor: UIColor(hex: "#D32F2F")
        )
        badgePlane.geometry?.firstMaterial?.diffuse.contents = img
    }
}

struct TrackBuildResult {
    let courseRoot: SCNNode
    let gates: [GatePairRuntime]
    let obstacles: [ObstacleRuntime]
    let coins: [CoinRuntime]
    let enemyWaves: [EnemyWaveRuntime]
    let bossNode: BossNode?
}

enum TrackBuilder {
    static func buildCourse(for level: LevelDefinition, highQuality: Bool) -> TrackBuildResult {
        let root = SCNNode()
        let mats = MaterialLibrary.shared
        let trackWidth = CGFloat(level.trackHalfWidth * 2.0)
        let extraArenaLen: Float = level.isBossLevel ? 18.0 : 28.0
        let totalTrackLen = level.length + extraArenaLen

        // 1. Main sky-bridge deck
        let deckGeo = SCNBox(width: trackWidth, height: 0.7, length: CGFloat(totalTrackLen + 14.0), chamferRadius: 0.08)
        let trackMat = SCNMaterial()
        trackMat.lightingModel = .physicallyBased
        if let tex = mats.texture(named: "track_albedo") {
            trackMat.diffuse.contents = tex
            trackMat.diffuse.wrapS = .repeat
            trackMat.diffuse.wrapT = .repeat
            trackMat.diffuse.contentsTransform = SCNMatrix4MakeScale(1, totalTrackLen / 10.0, 1)
        } else {
            trackMat.diffuse.contents = UIColor(hex: level.theme.trackTintHex)
        }
        trackMat.multiply.contents = UIColor(hex: level.theme.trackTintHex)
        trackMat.roughness.contents = 0.65
        deckGeo.materials = [trackMat]

        let deckNode = SCNNode(geometry: deckGeo)
        deckNode.simdPosition = SIMD3<Float>(0, -0.35, -(totalTrackLen * 0.5) + 4.0)
        deckNode.castsShadow = false
        root.addChildNode(deckNode)

        // Glowing side rails
        let railMat = mats.makeGlossyMaterial(
            color: UIColor(hex: level.theme.railHex),
            metalness: 0.35,
            roughness: 0.25,
            emission: UIColor(hex: level.theme.railHex).withAlphaComponent(0.35)
        )
        let railGeo = SCNBox(width: 0.28, height: 0.42, length: CGFloat(totalTrackLen + 14.0), chamferRadius: 0.05)
        railGeo.materials = [railMat]
        for side in [-1.0 as Float, 1.0 as Float] {
            let rail = SCNNode(geometry: railGeo)
            rail.simdPosition = SIMD3<Float>(side * (level.trackHalfWidth + 0.14), 0.12, -(totalTrackLen * 0.5) + 4.0)
            root.addChildNode(rail)
        }

        // Background floating pillars for 3D depth & speed sensation
        let pillarMat = mats.makeGlossyMaterial(
            color: UIColor(hex: level.theme.skyTopHex).withAlphaComponent(0.85),
            metalness: 0.2,
            roughness: 0.6
        )
        let pillarCount = highQuality ? 16 : 8
        for i in 0..<pillarCount {
            let zPos = -Float(i) * (totalTrackLen / Float(pillarCount))
            let side: Float = (i % 2 == 0) ? -1.0 : 1.0
            let pillarGeo = SCNBox(width: 2.2, height: 18.0, length: 2.2, chamferRadius: 0.25)
            pillarGeo.materials = [pillarMat]
            let pillar = SCNNode(geometry: pillarGeo)
            pillar.simdPosition = SIMD3<Float>(side * (level.trackHalfWidth + 5.8 + Float(i % 3) * 1.4), -6.5, zPos)
            root.addChildNode(pillar)
        }

        // 2. Multiplier Gates
        var gateRuntimes: [GatePairRuntime] = []
        let frameMat = mats.makeGlossyMaterial(color: UIColor(hex: "#ECEFF1"), metalness: 0.75, roughness: 0.2)
        let postGeo = SCNCylinder(radius: 0.14, height: 3.1)
        postGeo.materials = [frameMat]
        let topBarGeo = SCNBox(width: 4.15, height: 0.24, length: 0.24, chamferRadius: 0.05)
        topBarGeo.materials = [frameMat]

        for gateSpec in level.gates {
            let pairNode = SCNNode()
            pairNode.simdPosition = SIMD3<Float>(0, 0, -gateSpec.z)

            let leftPanel = makeGateSide(op: gateSpec.left, centerX: -2.2, postGeo: postGeo, topBarGeo: topBarGeo)
            let rightPanel = makeGateSide(op: gateSpec.right, centerX: 2.2, postGeo: postGeo, topBarGeo: topBarGeo)
            pairNode.addChildNode(leftPanel.container)
            pairNode.addChildNode(rightPanel.container)
            root.addChildNode(pairNode)

            gateRuntimes.append(
                GatePairRuntime(
                    spec: gateSpec,
                    pairNode: pairNode,
                    leftPanelNode: leftPanel.panel,
                    rightPanelNode: rightPanel.panel
                )
            )
        }

        // 3. Obstacles
        var obstacleRuntimes: [ObstacleRuntime] = []
        let metalMat = mats.makeGlossyMaterial(color: UIColor(hex: "#CFD8DC"), metalness: 0.9, roughness: 0.18)
        let hazardMat = SCNMaterial()
        hazardMat.lightingModel = .physicallyBased
        hazardMat.diffuse.contents = mats.texture(named: "hazard_stripes") ?? UIColor(hex: "#FFB300")
        hazardMat.roughness.contents = 0.45

        for obsSpec in level.obstacles {
            let obsRoot = SCNNode()
            obsRoot.simdPosition = SIMD3<Float>(0, 0, -obsSpec.z)
            let hazardNode = buildObstacleNode(spec: obsSpec, trackHalfWidth: level.trackHalfWidth, metalMat: metalMat, hazardMat: hazardMat)
            obsRoot.addChildNode(hazardNode)
            root.addChildNode(obsRoot)
            obstacleRuntimes.append(ObstacleRuntime(spec: obsSpec, rootNode: obsRoot, hazardNode: hazardNode))
        }

        // 4. Collectible Coins
        var coinRuntimes: [CoinRuntime] = []
        let coinGeo = ObjMeshLoader.shared.geometry(named: "coin_medallion") {
            SCNCylinder(radius: 0.36, height: 0.09)
        }
        let coinMat = SCNMaterial()
        coinMat.lightingModel = .physicallyBased
        coinMat.diffuse.contents = mats.texture(named: "coin_gold") ?? UIColor(hex: "#FFD740")
        coinMat.metalness.contents = 0.78
        coinMat.roughness.contents = 0.20
        coinMat.emission.contents = UIColor(hex: "#FFAB00").withAlphaComponent(0.25)
        coinGeo.materials = [coinMat]

        var nextCoinID = 1
        for row in level.coinRows {
            for i in 0..<row.count {
                let frac = row.count > 1 ? Float(i) / Float(row.count - 1) : 0.5
                let offsetX = sin(frac * .pi) * row.arcAmplitude
                let cx = max(-level.trackHalfWidth + 0.8, min(level.trackHalfWidth - 0.8, row.x + offsetX))
                let cz = row.startZ + Float(i) * row.spacing

                let coinNode = SCNNode(geometry: coinGeo)
                coinNode.simdPosition = SIMD3<Float>(cx, 0.72, -cz)
                coinNode.simdScale = SIMD3<Float>(repeating: 0.95)
                root.addChildNode(coinNode)
                coinRuntimes.append(CoinRuntime(id: nextCoinID, node: coinNode, x: cx, z: cz))
                nextCoinID += 1
            }
        }

        // 5. Enemy Waves
        var waveRuntimes: [EnemyWaveRuntime] = []
        for wave in level.enemyWaves {
            let waveRoot = SCNNode()
            waveRoot.simdPosition = SIMD3<Float>(wave.x, 0, -wave.z)

            let visualEnemies = CrowdMathEngine.computeVisualUnitCount(logicalCount: wave.count, highQuality: highQuality)
            var enemyUnits: [CrowdUnitNode] = []
            for idx in 0..<visualEnemies {
                let off = CrowdMathEngine.phyllotaxisOffset(index: idx, spacing: 0.42)
                let unit = CrowdUnitNode(isEnemy: true)
                unit.simdPosition = SIMD3<Float>(off.x, 0, off.z)
                unit.localOffset = SIMD2<Float>(off.x, off.z)
                unit.animPhase = Double(idx) * 0.45
                waveRoot.addChildNode(unit)
                enemyUnits.append(unit)
            }

            let badgeGeo = SCNPlane(width: 1.55, height: 0.72)
            let badgeMat = SCNMaterial()
            badgeMat.diffuse.contents = mats.counterBadgeImage(count: wave.count, backgroundColor: UIColor(hex: "#D32F2F"))
            badgeMat.isDoubleSided = true
            badgeMat.lightingModel = .constant
            badgeGeo.materials = [badgeMat]
            let badgeNode = SCNNode(geometry: badgeGeo)
            badgeNode.simdPosition = SIMD3<Float>(0, 2.05, 0)
            badgeNode.constraints = [SCNBillboardConstraint()]
            waveRoot.addChildNode(badgeNode)

            root.addChildNode(waveRoot)
            waveRuntimes.append(
                EnemyWaveRuntime(spec: wave, rootNode: waveRoot, units: enemyUnits, badgePlane: badgeNode)
            )
        }

        // 6. Finish Line, Castle & Multiplier Staircase OR Boss Arena
        let finishMat = SCNMaterial()
        finishMat.lightingModel = .physicallyBased
        finishMat.diffuse.contents = mats.texture(named: "finish_checker") ?? UIColor.white
        let finishPad = SCNBox(width: trackWidth, height: 0.12, length: 2.2, chamferRadius: 0)
        finishPad.materials = [finishMat]

        var createdBossNode: BossNode? = nil
        if let bossSpec = level.boss {
            // Boss Arena marker + Boss + Castle backdrop
            let arenaPad = SCNNode(geometry: finishPad)
            arenaPad.simdPosition = SIMD3<Float>(0, 0.02, -(bossSpec.z - 5.5))
            root.addChildNode(arenaPad)

            let boss = BossNode(spec: bossSpec)
            boss.simdPosition = SIMD3<Float>(0, 0, -bossSpec.z)
            root.addChildNode(boss)
            createdBossNode = boss

            let castle = buildCastleBackdrop(mats: mats, theme: level.theme)
            castle.simdPosition = SIMD3<Float>(0, 0, -(bossSpec.z + 8.5))
            root.addChildNode(castle)
        } else {
            let finishNode = SCNNode(geometry: finishPad)
            finishNode.simdPosition = SIMD3<Float>(0, 0.02, -level.length)
            root.addChildNode(finishNode)

            // Stepped Finish Multiplier Staircase
            let stepColors = ["#00B0FF", "#00E676", "#FFD740", "#FF6D00", "#FF1744"]
            let stepMults = ["×1.5", "×2.0", "×2.5", "×3.0", "×4.0"]
            for idx in 0..<stepColors.count {
                let stepZ = -(level.length + 3.2 + Float(idx) * 3.6)
                let stepH = CGFloat(0.45 + Float(idx) * 0.45)
                let stepGeo = SCNBox(width: trackWidth, height: stepH, length: 3.5, chamferRadius: 0.06)
                let stepMat = mats.makeGlossyMaterial(color: UIColor(hex: stepColors[idx]), metalness: 0.15, roughness: 0.35)
                let labelMat = SCNMaterial()
                labelMat.lightingModel = .constant
                labelMat.diffuse.contents = mats.stairMultiplierImage(text: stepMults[idx], accent: UIColor(hex: stepColors[idx]))
                stepGeo.materials = [labelMat, stepMat, labelMat, stepMat, stepMat, stepMat]

                let stepNode = SCNNode(geometry: stepGeo)
                stepNode.simdPosition = SIMD3<Float>(0, Float(stepH * 0.5), stepZ)
                root.addChildNode(stepNode)
            }

            let castle = buildCastleBackdrop(mats: mats, theme: level.theme)
            castle.simdPosition = SIMD3<Float>(0, 2.2, -(level.length + 22.5))
            root.addChildNode(castle)
        }

        return TrackBuildResult(
            courseRoot: root,
            gates: gateRuntimes,
            obstacles: obstacleRuntimes,
            coins: coinRuntimes,
            enemyWaves: waveRuntimes,
            bossNode: createdBossNode
        )
    }

    private static func makeGateSide(
        op: GateOperation,
        centerX: Float,
        postGeo: SCNGeometry,
        topBarGeo: SCNGeometry
    ) -> (container: SCNNode, panel: SCNNode) {
        let container = SCNNode()
        container.simdPosition = SIMD3<Float>(centerX, 0, 0)

        let leftPost = SCNNode(geometry: postGeo)
        leftPost.simdPosition = SIMD3<Float>(-1.95, 1.55, 0)
        container.addChildNode(leftPost)

        let rightPost = SCNNode(geometry: postGeo)
        rightPost.simdPosition = SIMD3<Float>(1.95, 1.55, 0)
        container.addChildNode(rightPost)

        let topBar = SCNNode(geometry: topBarGeo)
        topBar.simdPosition = SIMD3<Float>(0, 3.05, 0)
        container.addChildNode(topBar)

        let panelGeo = SCNPlane(width: 3.75, height: 2.35)
        let panelMat = SCNMaterial()
        panelMat.lightingModel = .constant
        panelMat.diffuse.contents = MaterialLibrary.shared.gatePanelImage(text: op.displayText, positive: op.isBeneficial)
        panelMat.isDoubleSided = true
        panelMat.transparency = 0.92
        panelGeo.materials = [panelMat]

        let panelNode = SCNNode(geometry: panelGeo)
        panelNode.simdPosition = SIMD3<Float>(0, 1.45, 0)
        container.addChildNode(panelNode)

        return (container, panelNode)
    }

    private static func buildObstacleNode(
        spec: ObstacleSpec,
        trackHalfWidth: Float,
        metalMat: SCNMaterial,
        hazardMat: SCNMaterial
    ) -> SCNNode {
        let holder = SCNNode()
        switch spec.kind {
        case .spinningSaw:
            holder.simdPosition = SIMD3<Float>(spec.x, 0, 0)
            let baseGeo = SCNBox(width: 2.2, height: 0.25, length: 0.45, chamferRadius: 0.05)
            baseGeo.materials = [hazardMat]
            let base = SCNNode(geometry: baseGeo)
            base.simdPosition = SIMD3<Float>(0, 0.12, 0)
            holder.addChildNode(base)

            let sawGeo = ObjMeshLoader.shared.geometry(named: "saw_blade") {
                SCNCylinder(radius: 1.15, height: 0.1)
            }
            sawGeo.materials = [metalMat]
            let saw = SCNNode(geometry: sawGeo)
            saw.name = "spinner"
            saw.simdPosition = SIMD3<Float>(0, 0.72, 0)
            saw.simdEulerAngles = SIMD3<Float>(.pi * 0.5, 0, 0)
            saw.simdScale = SIMD3<Float>(repeating: 1.05)
            holder.addChildNode(saw)

        case .pendulumHammer:
            holder.simdPosition = SIMD3<Float>(0, 0, 0)
            // Overhead arch
            let pillarGeo = SCNBox(width: 0.42, height: 4.6, length: 0.42, chamferRadius: 0.06)
            pillarGeo.materials = [hazardMat]
            for sx in [-1.0 as Float, 1.0 as Float] {
                let p = SCNNode(geometry: pillarGeo)
                p.simdPosition = SIMD3<Float>(sx * (trackHalfWidth - 0.1), 2.3, 0)
                holder.addChildNode(p)
            }
            let beamGeo = SCNBox(width: CGFloat(trackHalfWidth * 2.0), height: 0.35, length: 0.42, chamferRadius: 0.05)
            beamGeo.materials = [hazardMat]
            let beam = SCNNode(geometry: beamGeo)
            beam.simdPosition = SIMD3<Float>(0, 4.55, 0)
            holder.addChildNode(beam)

            let pivot = SCNNode()
            pivot.name = "pendulum"
            pivot.simdPosition = SIMD3<Float>(0, 4.45, 0)

            let shaftGeo = SCNCylinder(radius: 0.08, height: 3.45)
            shaftGeo.materials = [metalMat]
            let shaft = SCNNode(geometry: shaftGeo)
            shaft.simdPosition = SIMD3<Float>(0, -1.72, 0)
            pivot.addChildNode(shaft)

            let hammerGeo = ObjMeshLoader.shared.geometry(named: "warhammer") {
                SCNBox(width: 1.1, height: 0.65, length: 0.65, chamferRadius: 0.08)
            }
            hammerGeo.materials = [hazardMat]
            let hammer = SCNNode(geometry: hammerGeo)
            hammer.simdPosition = SIMD3<Float>(0, -3.55, 0)
            hammer.simdScale = SIMD3<Float>(repeating: 1.15)
            pivot.addChildNode(hammer)
            holder.addChildNode(pivot)

        case .movingCrusher:
            let blockGeo = SCNBox(width: CGFloat(spec.width), height: 1.55, length: 1.25, chamferRadius: 0.12)
            blockGeo.materials = [hazardMat]
            let block = SCNNode(geometry: blockGeo)
            block.name = "crusher"
            block.simdPosition = SIMD3<Float>(spec.x, 0.78, 0)
            holder.addChildNode(block)

        case .spikeBarrel:
            let barrelGeo = SCNCylinder(radius: 0.68, height: 1.45)
            let redMat = MaterialLibrary.shared.makeGlossyMaterial(color: UIColor(hex: "#D32F2F"), metalness: 0.25, roughness: 0.35)
            barrelGeo.materials = [redMat]
            let barrel = SCNNode(geometry: barrelGeo)
            barrel.name = "barrel"
            barrel.simdPosition = SIMD3<Float>(spec.x, 0.68, 0)
            barrel.simdEulerAngles = SIMD3<Float>(0, 0, .pi * 0.5)
            holder.addChildNode(barrel)

        case .narrowBridgeGap:
            // Hazard blocks on left and right sides forcing crowd into center channel
            let dangerMat = MaterialLibrary.shared.makeGlossyMaterial(
                color: UIColor(hex: "#FF1744"),
                metalness: 0.2,
                roughness: 0.3,
                emission: UIColor(hex: "#FF1744").withAlphaComponent(0.35)
            )
            let wallGeo = SCNBox(width: 2.6, height: 1.3, length: 1.4, chamferRadius: 0.1)
            wallGeo.materials = [dangerMat]
            for sx in [-1.0 as Float, 1.0 as Float] {
                let wall = SCNNode(geometry: wallGeo)
                wall.simdPosition = SIMD3<Float>(sx * 3.1, 0.65, 0)
                holder.addChildNode(wall)
            }
        }
        return holder
    }

    private static func buildCastleBackdrop(mats: MaterialLibrary, theme: LevelTheme) -> SCNNode {
        let castleGeo = ObjMeshLoader.shared.geometry(named: "castle_gate") {
            SCNBox(width: 7.0, height: 4.5, length: 2.0, chamferRadius: 0.2)
        }
        let wallMat = mats.makeGlossyMaterial(color: UIColor(hex: "#E8EEF7"), metalness: 0.15, roughness: 0.55)
        castleGeo.materials = [wallMat]
        let node = SCNNode(geometry: castleGeo)
        node.simdScale = SIMD3<Float>(repeating: 1.45)
        return node
    }
}
