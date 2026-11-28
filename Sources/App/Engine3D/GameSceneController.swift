import Foundation
import SceneKit
import UIKit

struct HUDStateSnapshot: Equatable, Sendable {
    let squadCount: Int
    let progress: Double
    let coinsInRun: Int
    let bossHP: Int
    let bossMaxHP: Int
    let bossName: String?
    let floatingPopupText: String?
    let floatingPopupPositive: Bool
    let popupSequenceID: Int
}

protocol GameSceneControllerDelegate: AnyObject {
    func gameSceneDidUpdateHUD(_ snapshot: HUDStateSnapshot)
    func gameSceneDidFinishRun(
        victory: Bool,
        peakCrowdCount: Int,
        survivingSoldiers: Int,
        enemiesDefeated: Int,
        bossDefeated: Bool,
        coinsCollected: Int
    )
}

final class GameSceneController: NSObject, SCNSceneRendererDelegate {
    enum Mode {
        case menuShowcase
        case playing
        case paused
        case ended
    }

    private enum RunPhase {
        case running
        case clashing(EnemyWaveRuntime)
        case bossFight
        case finishSprint(timer: Float)
    }

    let scene = SCNScene()
    weak var delegate: GameSceneControllerDelegate?

    private let worldRoot = SCNNode()
    private let cameraNode = SCNNode()
    private let sunLightNode = SCNNode()
    private let squadRootNode = SCNNode()
    private let squadBadgePlane = SCNNode()

    private var mode: Mode = .menuShowcase
    private var runPhase: RunPhase = .running

    private var activeLevel: LevelDefinition?
    private var activeSkin: SquadSkin = UpgradeSystem.skins[0]
    private var highQuality: Bool = true
    private var attackMultiplier: Double = 1.0
    private var armorMitigation: Double = 0.0

    private var courseBuild: TrackBuildResult?
    private var squadUnits: [CrowdUnitNode] = []
    private var logicalCrowdCount: Int = 1
    private var peakCrowdCount: Int = 1
    private var enemiesDefeatedInRun: Int = 0
    private var coinsInRun: Int = 0

    private var bossCurrentHP: Int = 0
    private var bossAttackTimer: Double = 0
    private var bossDPSTickAccumulator: Double = 0
    private var clashTickAccumulator: Double = 0

    private var squadX: Float = 0
    private var targetSquadX: Float = 0
    private var progressZ: Float = 0
    private var shakeIntensity: Float = 0

    private var pendingSteerDelta: Float = 0
    private let inputLock = NSLock()

    private var lastUpdateTime: TimeInterval = 0
    private var elapsedTime: TimeInterval = 0
    private var lastHUDPushTime: TimeInterval = 0

    private var popupText: String?
    private var popupPositive: Bool = true
    private var popupSeqID: Int = 0

    override init() {
        super.init()
        setupBaseScene()
    }

    private func setupBaseScene() {
        scene.rootNode.addChildNode(worldRoot)

        let camera = SCNCamera()
        camera.fieldOfView = 56
        camera.zNear = 0.3
        camera.zFar = 180
        cameraNode.camera = camera
        cameraNode.simdPosition = SIMD3<Float>(0, 6.8, 10.5)
        cameraNode.simdEulerAngles = SIMD3<Float>(-0.46, 0, 0)
        scene.rootNode.addChildNode(cameraNode)

        let ambientLight = SCNLight()
        ambientLight.type = .ambient
        ambientLight.intensity = 520
        ambientLight.color = UIColor(white: 0.94, alpha: 1.0)
        let ambientNode = SCNNode()
        ambientNode.light = ambientLight
        scene.rootNode.addChildNode(ambientNode)

        let sun = SCNLight()
        sun.type = .directional
        sun.intensity = 1050
        sun.castsShadow = true
        sun.shadowRadius = 2.5
        sun.shadowSampleCount = 2
        sun.shadowMode = .deferred
        sun.orthographicScale = 16
        sun.zNear = 1
        sun.zFar = 65
        sun.shadowColor = UIColor.black.withAlphaComponent(0.28)
        sunLightNode.light = sun
        sunLightNode.simdEulerAngles = SIMD3<Float>(-0.95, 0.48, 0)
        scene.rootNode.addChildNode(sunLightNode)

        setupSquadBadge()
        worldRoot.addChildNode(squadRootNode)
    }

    private func setupSquadBadge() {
        let plane = SCNPlane(width: 1.55, height: 0.72)
        let mat = SCNMaterial()
        mat.lightingModel = .constant
        mat.isDoubleSided = true
        mat.diffuse.contents = MaterialLibrary.shared.counterBadgeImage(count: 1, backgroundColor: UIColor(hex: "#0288D1"))
        plane.materials = [mat]
        squadBadgePlane.geometry = plane
        squadBadgePlane.simdPosition = SIMD3<Float>(0, 2.2, 0)
        squadBadgePlane.constraints = [SCNBillboardConstraint()]
        squadRootNode.addChildNode(squadBadgePlane)
    }

    func enterMenuShowcase(skin: SquadSkin, theme: LevelTheme) {
        mode = .menuShowcase
        activeSkin = skin
        activeLevel = nil
        clearCourse()

        scene.background.contents = MaterialLibrary.shared.skyGradientImage(
            topHex: theme.skyTopHex,
            bottomHex: theme.skyBottomHex
        )

        // Showcase podium
        let podiumGeo = SCNCylinder(radius: 4.2, height: 0.6)
        podiumGeo.materials = [
            MaterialLibrary.shared.makeGlossyMaterial(color: UIColor(hex: theme.trackTintHex), metalness: 0.25, roughness: 0.4)
        ]
        let podium = SCNNode(geometry: podiumGeo)
        podium.simdPosition = SIMD3<Float>(0, -0.3, 0)
        worldRoot.addChildNode(podium)

        let ringGeo = SCNTorus(ringRadius: 4.25, pipeRadius: 0.12)
        ringGeo.materials = [
            MaterialLibrary.shared.makeGlossyMaterial(
                color: UIColor(hex: theme.railHex),
                metalness: 0.5,
                roughness: 0.2,
                emission: UIColor(hex: theme.railHex).withAlphaComponent(0.55)
            )
        ]
        let ring = SCNNode(geometry: ringGeo)
        ring.simdPosition = SIMD3<Float>(0, 0.0, 0)
        worldRoot.addChildNode(ring)

        squadRootNode.simdPosition = .zero
        squadRootNode.simdEulerAngles = .zero
        squadBadgePlane.isHidden = true
        rebuildSquadVisuals(targetCount: 9)

        cameraNode.simdPosition = SIMD3<Float>(0, 3.6, 7.6)
        cameraNode.simdEulerAngles = SIMD3<Float>(-0.34, 0, 0)
        sunLightNode.simdPosition = SIMD3<Float>(4, 15, 6)
    }

    func startRun(level: LevelDefinition, profile: PlayerProfile) {
        activeLevel = level
        activeSkin = UpgradeSystem.skin(withID: profile.selectedSkinID)
        highQuality = profile.highQualityGraphics
        attackMultiplier = UpgradeSystem.attackMultiplier(level: profile.level(for: .attackPower))
        armorMitigation = UpgradeSystem.armorMitigation(level: profile.level(for: .armorShield))

        clearCourse()
        scene.background.contents = MaterialLibrary.shared.skyGradientImage(
            topHex: level.theme.skyTopHex,
            bottomHex: level.theme.skyBottomHex
        )

        let built = TrackBuilder.buildCourse(for: level, highQuality: highQuality)
        courseBuild = built
        worldRoot.addChildNode(built.courseRoot)

        logicalCrowdCount = UpgradeSystem.startingSoldiers(level: profile.level(for: .startingSoldiers))
        peakCrowdCount = logicalCrowdCount
        enemiesDefeatedInRun = 0
        coinsInRun = 0
        squadX = 0
        targetSquadX = 0
        progressZ = 0
        shakeIntensity = 0
        lastUpdateTime = 0
        elapsedTime = 0
        clashTickAccumulator = 0
        bossDPSTickAccumulator = 0
        bossAttackTimer = 0
        bossCurrentHP = level.boss?.maxHP ?? 0
        popupText = nil

        runPhase = .running
        mode = .playing

        squadRootNode.simdPosition = .zero
        squadRootNode.simdEulerAngles = .zero
        squadBadgePlane.isHidden = false
        updateSquadBadge()
        rebuildSquadVisuals(targetCount: logicalCrowdCount)
        pushHUD(force: true)
    }

    func setPaused(_ paused: Bool) {
        if paused, mode == .playing {
            mode = .paused
        } else if !paused, mode == .paused {
            lastUpdateTime = 0
            mode = .playing
        }
    }

    func steerByNormalizedScreenDelta(_ dxNormalized: Float) {
        guard mode == .playing else { return }
        inputLock.lock()
        pendingSteerDelta += dxNormalized
        inputLock.unlock()
    }

    private func clearCourse() {
        courseBuild?.courseRoot.removeFromParentNode()
        courseBuild = nil
        for child in worldRoot.childNodes where child !== squadRootNode {
            child.removeFromParentNode()
        }
        for unit in squadUnits {
            unit.removeFromParentNode()
        }
        squadUnits.removeAll()
    }

    private func rebuildSquadVisuals(targetCount: Int) {
        let desiredVisual = (mode == .menuShowcase)
            ? targetCount
            : CrowdMathEngine.computeVisualUnitCount(logicalCount: targetCount, highQuality: highQuality)

        while squadUnits.count < desiredVisual {
            let idx = squadUnits.count
            let isLeader = (idx == 0)
            let unit = CrowdUnitNode(isEnemy: false, skin: activeSkin, isLeader: isLeader)
            let off = CrowdMathEngine.phyllotaxisOffset(index: idx, spacing: 0.44)
            unit.localOffset = SIMD2<Float>(off.x, off.z)
            unit.simPosition = unit.localOffset
            unit.simdPosition = SIMD3<Float>(off.x, 0, off.z)
            unit.animPhase = Double(idx) * 0.42
            unit.spawnPopTimer = 1.0
            squadRootNode.addChildNode(unit)
            squadUnits.append(unit)
        }

        while squadUnits.count > desiredVisual {
            let removed = squadUnits.removeLast()
            VFXFactory.spawnPopPuff(
                in: worldRoot,
                at: squadRootNode.simdPosition + removed.simdPosition + SIMD3<Float>(0, 0.5, 0),
                color: UIColor(hex: activeSkin.primaryHex)
            )
            removed.removeFromParentNode()
        }
    }

    private func updateSquadBadge() {
        let img = MaterialLibrary.shared.counterBadgeImage(
            count: max(0, logicalCrowdCount),
            backgroundColor: UIColor(hex: "#0288D1")
        )
        squadBadgePlane.geometry?.firstMaterial?.diffuse.contents = img
    }

    private func showPopup(_ text: String, positive: Bool) {
        popupText = text
        popupPositive = positive
        popupSeqID += 1
        pushHUD(force: true)
    }

    // MARK: - SCNSceneRendererDelegate

    func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
        if lastUpdateTime == 0 {
            lastUpdateTime = time
        }
        let rawDt = Float(time - lastUpdateTime)
        lastUpdateTime = time
        let dt = min(0.05, max(0.001, rawDt))
        elapsedTime += Double(dt)

        if mode == .menuShowcase {
            updateMenuShowcase(time: elapsedTime)
            return
        }

        guard mode == .playing, let level = activeLevel, let course = courseBuild else {
            return
        }

        // Apply queued touch steering
        inputLock.lock()
        let delta = pendingSteerDelta
        pendingSteerDelta = 0
        inputLock.unlock()

        let crowdMargin = min(1.8, CrowdMathEngine.crowdRadius(for: squadUnits.count) * 0.55)
        let maxX = max(0.6, level.trackHalfWidth - crowdMargin)
        if abs(delta) > 0.0001 {
            targetSquadX = max(-maxX, min(maxX, targetSquadX + delta * (level.trackHalfWidth * 2.15)))
        } else {
            targetSquadX = max(-maxX, min(maxX, targetSquadX))
        }

        let prevX = squadX
        squadX += (targetSquadX - squadX) * min(1.0, 16.0 * dt)
        let leanX = max(-1.0, min(1.0, (squadX - prevX) / max(0.001, dt * 6.0)))

        // Animate world hazards & coins
        animateCourseObjects(course: course, time: elapsedTime, dt: dt)

        switch runPhase {
        case .running:
            progressZ += level.runSpeed * dt
            updateSquadPositions(dt: dt, time: elapsedTime, leanX: leanX, attacking: false)
            handleGates(level: level, course: course)
            if mode != .playing { return }
            handleCoins(course: course)
            handleObstacles(level: level, course: course, dt: dt)
            if mode != .playing { return }
            checkEnemyEngagement(course: course)
            checkBossOrFinish(level: level)

        case .clashing(let wave):
            updateClash(wave: wave, level: level, dt: dt, time: elapsedTime)

        case .bossFight:
            updateBossFight(level: level, course: course, dt: dt, time: elapsedTime)

        case .finishSprint(let timer):
            let nextTimer = timer + dt
            progressZ += level.runSpeed * 1.12 * dt
            updateSquadPositions(dt: dt, time: elapsedTime, leanX: 0, attacking: false)
            for unit in squadUnits {
                unit.animateVictory(time: elapsedTime)
            }
            if nextTimer >= 1.35 {
                finishRun(victory: true, bossDefeated: false)
            } else {
                runPhase = .finishSprint(timer: nextTimer)
            }
        }

        updateCamera(level: level, dt: dt)
        pushHUD(force: false)
    }

    private func updateMenuShowcase(time: TimeInterval) {
        squadRootNode.simdEulerAngles = SIMD3<Float>(0, Float(time * 0.45), 0)
        for unit in squadUnits {
            unit.animateRun(time: time, leanX: 0)
        }
    }

    private func animateCourseObjects(course: TrackBuildResult, time: TimeInterval, dt: Float) {
        for gate in course.gates where !gate.triggered && gate.spec.movingSpeed > 0 {
            let offX = Float(sin(time * Double(gate.spec.movingSpeed))) * gate.spec.moveAmplitude
            gate.currentOffsetX = offX
            gate.pairNode.simdPosition.x = offX
        }

        for obs in course.obstacles {
            if obs.hitCooldown > 0 {
                obs.hitCooldown = max(0, obs.hitCooldown - dt)
            }
            switch obs.spec.kind {
            case .spinningSaw:
                if let spinner = obs.hazardNode.childNode(withName: "spinner", recursively: true) {
                    spinner.simdEulerAngles.y += obs.spec.speed * 2.2 * dt
                }
            case .pendulumHammer:
                if let pend = obs.hazardNode.childNode(withName: "pendulum", recursively: true) {
                    let angle = Float(sin(time * Double(obs.spec.speed) + Double(obs.spec.phase))) * 0.92
                    pend.simdEulerAngles.z = angle
                    obs.currentWorldX = sin(angle) * 3.55
                }
            case .movingCrusher:
                if let crusher = obs.hazardNode.childNode(withName: "crusher", recursively: true) {
                    let limit = (activeLevel?.trackHalfWidth ?? 4.6) - 1.45
                    let x = Float(sin(time * Double(obs.spec.speed) + Double(obs.spec.phase))) * limit
                    crusher.simdPosition.x = x
                    obs.currentWorldX = x
                }
            case .spikeBarrel:
                if let barrel = obs.hazardNode.childNode(withName: "barrel", recursively: true) {
                    barrel.simdEulerAngles.x += obs.spec.speed * 2.5 * dt
                }
            case .narrowBridgeGap:
                break
            }
        }

        for coin in course.coins where !coin.collected {
            coin.node.simdEulerAngles.y += 3.2 * dt
        }

        for wave in course.enemyWaves where !wave.defeated && wave.spec.patrolAmplitude > 0 {
            if case .clashing(let activeWave) = runPhase, activeWave === wave {
                continue
            }
            let x = wave.spec.x + Float(sin(time * 1.45)) * wave.spec.patrolAmplitude
            let clamped = max(-(activeLevel?.trackHalfWidth ?? 4.6) + 1.1, min((activeLevel?.trackHalfWidth ?? 4.6) - 1.1, x))
            wave.currentX = clamped
            wave.rootNode.simdPosition.x = clamped
        }
    }

    private func updateSquadPositions(dt: Float, time: TimeInterval, leanX: Float, attacking: Bool) {
        let riseY: Float
        if case .finishSprint = runPhase, let level = activeLevel {
            let past = max(0, progressZ - level.length)
            riseY = min(2.4, past * 0.11)
        } else {
            riseY = 0
        }

        squadRootNode.simdPosition = SIMD3<Float>(squadX, riseY, -progressZ)

        for unit in squadUnits {
            if unit.spawnPopTimer > 0 {
                unit.spawnPopTimer = max(0, unit.spawnPopTimer - dt * 3.2)
            }
            unit.simPosition += (unit.localOffset - unit.simPosition) * min(1.0, 12.0 * dt)
            unit.simdPosition = SIMD3<Float>(unit.simPosition.x, 0, unit.simPosition.y)
            if attacking {
                unit.animateAttack(time: time)
            } else {
                unit.animateRun(time: time, leanX: leanX)
            }
        }
    }

    private func handleGates(level: LevelDefinition, course: TrackBuildResult) {
        for gate in course.gates where !gate.triggered {
            if progressZ >= gate.spec.z {
                gate.triggered = true
                let chooseLeft = squadX < gate.currentOffsetX
                let op = chooseLeft ? gate.spec.left : gate.spec.right
                let newCount = CrowdMathEngine.applyGate(op, to: logicalCrowdCount)
                let delta = newCount - logicalCrowdCount
                logicalCrowdCount = newCount
                peakCrowdCount = max(peakCrowdCount, logicalCrowdCount)

                let chosenPanel = chooseLeft ? gate.leftPanelNode : gate.rightPanelNode
                let otherPanel = chooseLeft ? gate.rightPanelNode : gate.leftPanelNode
                chosenPanel.runAction(.sequence([.scale(to: 1.25, duration: 0.08), .fadeOut(duration: 0.12)]))
                otherPanel.runAction(.fadeAlpha(to: 0.22, duration: 0.18))

                VFXFactory.spawnGateBurst(
                    in: worldRoot,
                    at: SIMD3<Float>(squadX, 1.2, -gate.spec.z),
                    positive: op.isBeneficial
                )

                SoundManager.shared.play(op.isBeneficial ? .gateGood : .gateBad)
                HapticManager.shared.playGate(positive: op.isBeneficial)

                let signPrefix = delta >= 0 ? "+" : ""
                showPopup("\(op.displayText) (\(signPrefix)\(delta))", positive: op.isBeneficial)

                rebuildSquadVisuals(targetCount: logicalCrowdCount)
                updateSquadBadge()

                if logicalCrowdCount <= 0 {
                    finishRun(victory: false, bossDefeated: false)
                    return
                }
            }
        }
    }

    private func handleCoins(course: TrackBuildResult) {
        let radius = CrowdMathEngine.crowdRadius(for: logicalCrowdCount) + 0.65
        for coin in course.coins where !coin.collected {
            if abs(coin.z - progressZ) < 1.15 && abs(coin.x - squadX) < radius {
                coin.collected = true
                coinsInRun += 5
                coin.node.removeFromParentNode()
                VFXFactory.spawnCoinSparkle(in: worldRoot, at: SIMD3<Float>(coin.x, 0.85, -coin.z))
                SoundManager.shared.play(.coinPickup, volume: 0.65)
                HapticManager.shared.playCoin()
                pushHUD(force: true)
            }
        }
    }

    private func handleObstacles(level: LevelDefinition, course: TrackBuildResult, dt: Float) {
        let squadRad = min(2.2, CrowdMathEngine.crowdRadius(for: logicalCrowdCount) * 0.72)

        for obs in course.obstacles where obs.hitCooldown <= 0 {
            let dz = abs(obs.spec.z - progressZ)
            guard dz < 1.15 else { continue }

            let hit: Bool
            switch obs.spec.kind {
            case .narrowBridgeGap:
                // Center channel [-1.75, 1.75] is safe; outside gets clipped
                hit = abs(squadX) + squadRad * 0.55 > 1.85
            case .pendulumHammer, .movingCrusher, .spinningSaw, .spikeBarrel:
                let dx = abs(obs.currentWorldX - squadX)
                hit = dx < (obs.spec.width * 0.5 + squadRad * 0.65)
            }

            if hit {
                obs.hitCooldown = 0.36
                let rawLoss = max(1, obs.spec.damagePerHit)
                let mitigatedLoss = max(1, Int((Double(rawLoss) * (1.0 - armorMitigation)).rounded()))
                logicalCrowdCount = max(0, logicalCrowdCount - mitigatedLoss)
                shakeIntensity = 0.25

                SoundManager.shared.play(.soldierPop, volume: 0.75)
                HapticManager.shared.playClashTick()
                showPopup("-\(mitigatedLoss)", positive: false)

                rebuildSquadVisuals(targetCount: logicalCrowdCount)
                updateSquadBadge()

                if logicalCrowdCount <= 0 {
                    finishRun(victory: false, bossDefeated: false)
                    return
                }
            }
        }
    }

    private func checkEnemyEngagement(course: TrackBuildResult) {
        for wave in course.enemyWaves where !wave.defeated {
            let dz = wave.spec.z - progressZ
            if dz < 3.4 && dz > -2.5 {
                // Move squad slightly toward wave X for direct melee clash
                runPhase = .clashing(wave)
                clashTickAccumulator = 0
                return
            }
        }
    }

    private func updateClash(wave: EnemyWaveRuntime, level: LevelDefinition, dt: Float, time: TimeInterval) {
        // Pull squad smoothly toward enemy formation center
        targetSquadX += (wave.currentX - targetSquadX) * min(1.0, 5.0 * dt)
        squadX += (targetSquadX - squadX) * min(1.0, 8.0 * dt)
        progressZ += (wave.spec.z - progressZ - 1.2) * min(1.0, 4.5 * dt)

        updateSquadPositions(dt: dt, time: time, leanX: 0, attacking: true)
        for enemy in wave.units {
            enemy.animateAttack(time: time)
        }

        clashTickAccumulator += Double(dt)
        if clashTickAccumulator >= 0.075 {
            clashTickAccumulator = 0
            let stepPlayerDamage = max(1, Int((1.0 * attackMultiplier).rounded()))
            let armorSurvives = Double.random(in: 0...1) < armorMitigation
            let stepPlayerLoss = armorSurvives ? 0 : 1

            let actualEnemyLoss = min(wave.logicalCount, stepPlayerDamage)
            wave.logicalCount -= actualEnemyLoss
            enemiesDefeatedInRun += actualEnemyLoss
            logicalCrowdCount = max(0, logicalCrowdCount - stepPlayerLoss)

            let desiredEnemyVisual = CrowdMathEngine.computeVisualUnitCount(
                logicalCount: wave.logicalCount,
                highQuality: highQuality
            )
            while wave.units.count > desiredEnemyVisual {
                let removed = wave.units.removeLast()
                VFXFactory.spawnPopPuff(
                    in: worldRoot,
                    at: wave.rootNode.simdPosition + removed.simdPosition + SIMD3<Float>(0, 0.5, 0),
                    color: UIColor(hex: "#FF5252")
                )
                removed.removeFromParentNode()
            }
            wave.updateBadge()

            rebuildSquadVisuals(targetCount: logicalCrowdCount)
            updateSquadBadge()
            SoundManager.shared.play(.hitClash, volume: 0.55)
            HapticManager.shared.playClashTick()

            if wave.logicalCount <= 0 {
                wave.defeated = true
                wave.rootNode.removeFromParentNode()
                runPhase = .running
                pushHUD(force: true)
            } else if logicalCrowdCount <= 0 {
                finishRun(victory: false, bossDefeated: false)
            }
        }
    }

    private func checkBossOrFinish(level: LevelDefinition) {
        if let bossSpec = level.boss {
            if progressZ >= bossSpec.z - 4.2 {
                runPhase = .bossFight
                bossAttackTimer = 0
                bossDPSTickAccumulator = 0
                pushHUD(force: true)
            }
        } else if progressZ >= level.length {
            SoundManager.shared.play(.victoryFanfare)
            HapticManager.shared.playVictory()
            VFXFactory.spawnVictoryConfetti(in: worldRoot, at: SIMD3<Float>(0, 2.5, -(level.length + 5.0)))
            runPhase = .finishSprint(timer: 0)
        }
    }

    private func updateBossFight(level: LevelDefinition, course: TrackBuildResult, dt: Float, time: TimeInterval) {
        guard let bossSpec = level.boss, let bossNode = course.bossNode else { return }

        // Surround Boss at arena center
        targetSquadX = 0
        squadX += (0 - squadX) * min(1.0, 6.0 * dt)
        progressZ += ((bossSpec.z - 2.6) - progressZ) * min(1.0, 5.0 * dt)

        updateSquadPositions(dt: dt, time: time, leanX: 0, attacking: true)

        bossAttackTimer += Double(dt)
        let chargeProgress = Float(bossAttackTimer / bossSpec.attackInterval)
        bossNode.updateAnimation(time: time, dt: dt, attackChargeProgress: chargeProgress, isFighting: true)

        // Squad deals continuous DPS to Boss
        bossDPSTickAccumulator += Double(dt)
        if bossDPSTickAccumulator >= 0.14 {
            bossDPSTickAccumulator = 0
            let dpsSlice = max(1, Int((Double(max(1, logicalCrowdCount)) * 0.15 * attackMultiplier).rounded()))
            bossCurrentHP = max(0, bossCurrentHP - dpsSlice)
            bossNode.triggerHitFlash()
            SoundManager.shared.play(.hitClash, volume: 0.45)

            if bossCurrentHP <= 0 {
                bossNode.playDefeatCollapse()
                shakeIntensity = 0.45
                SoundManager.shared.play(.victoryFanfare)
                HapticManager.shared.playVictory()
                VFXFactory.spawnVictoryConfetti(in: worldRoot, at: SIMD3<Float>(0, 3.0, -bossSpec.z))
                showPopup("BOSS VAINCU !", positive: true)
                finishRun(victory: true, bossDefeated: true)
                return
            }
        }

        // Boss ground slam attack
        if bossAttackTimer >= bossSpec.attackInterval {
            bossAttackTimer = 0
            bossNode.playSlamSwing()
            shakeIntensity = 0.40
            VFXFactory.spawnShockwaveRing(
                in: worldRoot,
                at: SIMD3<Float>(0, 0.12, -(bossSpec.z - 1.5)),
                maxRadius: bossSpec.slamRadius,
                color: UIColor(hex: "#FF1744")
            )
            SoundManager.shared.play(.bossSlam)
            HapticManager.shared.playBossSlam()

            let killCount = max(1, Int((Double(bossSpec.slamSoldierKill) * (1.0 - armorMitigation)).rounded()))
            logicalCrowdCount = max(0, logicalCrowdCount - killCount)
            showPopup("-\(killCount)", positive: false)
            rebuildSquadVisuals(targetCount: logicalCrowdCount)
            updateSquadBadge()

            if logicalCrowdCount <= 0 {
                finishRun(victory: false, bossDefeated: false)
            }
        }
    }

    private func finishRun(victory: Bool, bossDefeated: Bool) {
        guard mode == .playing else { return }
        mode = .ended
        if !victory {
            SoundManager.shared.play(.defeatSting)
            HapticManager.shared.playDefeat()
        }
        pushHUD(force: true)

        let survivors = max(0, logicalCrowdCount)
        let enemiesKilled = enemiesDefeatedInRun
        let peak = peakCrowdCount
        let coins = coinsInRun

        DispatchQueue.main.asyncAfter(deadline: .now() + (victory ? 0.55 : 0.35)) { [weak self] in
            self?.delegate?.gameSceneDidFinishRun(
                victory: victory,
                peakCrowdCount: peak,
                survivingSoldiers: survivors,
                enemiesDefeated: enemiesKilled,
                bossDefeated: bossDefeated,
                coinsCollected: coins
            )
        }
    }

    private func updateCamera(level: LevelDefinition, dt: Float) {
        let crowdZoom = min(4.2, Float(sqrt(Double(max(1, logicalCrowdCount)))) * 0.28)
        var targetCamPos = SIMD3<Float>(
            squadX * 0.42,
            7.4 + crowdZoom * 0.72,
            -progressZ + 11.2 + crowdZoom
        )
        var targetEuler = SIMD3<Float>(-0.48, 0, 0)

        if case .bossFight = runPhase {
            targetCamPos = SIMD3<Float>(squadX * 0.25, 8.6, -progressZ + 13.4)
            targetEuler = SIMD3<Float>(-0.44, 0, 0)
        }

        if shakeIntensity > 0.001 {
            shakeIntensity = max(0, shakeIntensity - dt * 1.4)
            if shakeIntensity > 0.001 {
                targetCamPos.x += Float.random(in: -shakeIntensity...shakeIntensity)
                targetCamPos.y += Float.random(in: -shakeIntensity...shakeIntensity) * 0.6
            }
        }

        cameraNode.simdPosition += (targetCamPos - cameraNode.simdPosition) * min(1.0, 9.5 * dt)
        cameraNode.simdEulerAngles += (targetEuler - cameraNode.simdEulerAngles) * min(1.0, 8.0 * dt)
        sunLightNode.simdPosition = SIMD3<Float>(6, 18, -progressZ + 8)
    }

    private func pushHUD(force: Bool) {
        let now = elapsedTime
        if !force && (now - lastHUDPushTime) < 0.04 { return }
        lastHUDPushTime = now

        guard let level = activeLevel else { return }
        let total = max(1.0, Double(level.length))
        let prog = min(1.0, max(0.0, Double(progressZ) / total))

        let snap = HUDStateSnapshot(
            squadCount: logicalCrowdCount,
            progress: prog,
            coinsInRun: coinsInRun,
            bossHP: bossCurrentHP,
            bossMaxHP: level.boss?.maxHP ?? 0,
            bossName: level.boss?.name,
            floatingPopupText: popupText,
            floatingPopupPositive: popupPositive,
            popupSequenceID: popupSeqID
        )
        DispatchQueue.main.async { [weak self] in
            self?.delegate?.gameSceneDidUpdateHUD(snap)
        }
    }
}
