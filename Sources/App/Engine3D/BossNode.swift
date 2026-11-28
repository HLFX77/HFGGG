import SceneKit
import UIKit

final class BossNode: SCNNode {
    let spec: BossSpec

    private let bodyPivot = SCNNode()
    private let torsoNode: SCNNode
    private let coreNode: SCNNode
    private let headNode: SCNNode
    private let helmetNode: SCNNode
    private let rightArmPivot = SCNNode()
    private let leftArmPivot = SCNNode()
    private let leftLegPivot = SCNNode()
    private let rightLegPivot = SCNNode()
    private let axeNode: SCNNode
    private let warningRingNode: SCNNode

    private var primaryMaterial: SCNMaterial
    private var flashTimer: Float = 0

    init(spec: BossSpec) {
        self.spec = spec
        let primary = UIColor(hex: spec.theme.primaryHex)
        let accent = UIColor(hex: spec.theme.accentHex)

        self.primaryMaterial = MaterialLibrary.shared.makeGlossyMaterial(color: primary, metalness: 0.45, roughness: 0.28)
        let accentMat = MaterialLibrary.shared.makeGlossyMaterial(
            color: accent,
            metalness: 0.6,
            roughness: 0.2,
            emission: accent.withAlphaComponent(0.35)
        )
        let eyeMat = MaterialLibrary.shared.makeGlossyMaterial(
            color: .white,
            metalness: 0.1,
            roughness: 0.1,
            emission: UIColor(hex: "#FF1744")
        )
        let axeMat = MaterialLibrary.shared.makeGlossyMaterial(color: UIColor(hex: "#CFD8DC"), metalness: 0.9, roughness: 0.16)

        let torsoGeo = SCNBox(width: 1.45, height: 1.65, length: 0.95, chamferRadius: 0.22)
        torsoGeo.materials = [primaryMaterial]
        self.torsoNode = SCNNode(geometry: torsoGeo)

        let coreGeo = SCNSphere(radius: 0.32)
        coreGeo.materials = [accentMat]
        self.coreNode = SCNNode(geometry: coreGeo)

        let headGeo = SCNSphere(radius: 0.44)
        headGeo.materials = [primaryMaterial]
        self.headNode = SCNNode(geometry: headGeo)

        let helmGeo = ObjMeshLoader.shared.geometry(named: "boss_helmet") {
            SCNCone(topRadius: 0.1, bottomRadius: 0.55, height: 0.7)
        }
        helmGeo.materials = [accentMat]
        self.helmetNode = SCNNode(geometry: helmGeo)

        let axeGeo = ObjMeshLoader.shared.geometry(named: "boss_axe") {
            SCNBox(width: 0.9, height: 2.2, length: 0.15, chamferRadius: 0.04)
        }
        axeGeo.materials = [axeMat]
        self.axeNode = SCNNode(geometry: axeGeo)

        let ringGeo = SCNTorus(ringRadius: CGFloat(spec.slamRadius), pipeRadius: 0.08)
        ringGeo.materials = [
            MaterialLibrary.shared.makeGlossyMaterial(
                color: UIColor(hex: "#FF1744"),
                metalness: 0.0,
                roughness: 0.4,
                emission: UIColor(hex: "#FF1744").withAlphaComponent(0.85)
            )
        ]
        self.warningRingNode = SCNNode(geometry: ringGeo)

        super.init()

        // Boss faces incoming player (+Z)
        bodyPivot.simdPosition = SIMD3<Float>(0, 1.35, 0)
        addChildNode(bodyPivot)

        torsoNode.simdPosition = SIMD3<Float>(0, 0.70, 0)
        torsoNode.castsShadow = true
        bodyPivot.addChildNode(torsoNode)

        coreNode.simdPosition = SIMD3<Float>(0, 0.78, 0.42)
        bodyPivot.addChildNode(coreNode)

        // Shoulder pauldrons
        for side in [-1.0 as Float, 1.0 as Float] {
            let pauldronGeo = SCNSphere(radius: 0.42)
            pauldronGeo.materials = [accentMat]
            let pauldron = SCNNode(geometry: pauldronGeo)
            pauldron.simdPosition = SIMD3<Float>(side * 0.92, 1.32, 0)
            pauldron.simdScale = SIMD3<Float>(1.1, 0.78, 1.0)
            bodyPivot.addChildNode(pauldron)
        }

        headNode.simdPosition = SIMD3<Float>(0, 1.85, 0.05)
        bodyPivot.addChildNode(headNode)

        helmetNode.simdPosition = SIMD3<Float>(0, 0.14, 0)
        helmetNode.simdScale = SIMD3<Float>(repeating: 1.42)
        headNode.addChildNode(helmetNode)

        for side in [-1.0 as Float, 1.0 as Float] {
            let eyeGeo = SCNSphere(radius: 0.085)
            eyeGeo.materials = [eyeMat]
            let eye = SCNNode(geometry: eyeGeo)
            eye.simdPosition = SIMD3<Float>(side * 0.16, 0.04, 0.39)
            headNode.addChildNode(eye)
        }

        // Right arm + giant battle axe
        rightArmPivot.simdPosition = SIMD3<Float>(1.02, 1.24, 0)
        let armGeo = SCNCapsule(capRadius: 0.24, height: 1.15)
        armGeo.materials = [primaryMaterial]
        let rArm = SCNNode(geometry: armGeo)
        rArm.simdPosition = SIMD3<Float>(0, -0.46, 0)
        rightArmPivot.addChildNode(rArm)

        axeNode.simdPosition = SIMD3<Float>(0.05, -0.95, 0.65)
        axeNode.simdScale = SIMD3<Float>(repeating: 1.75)
        axeNode.simdEulerAngles = SIMD3<Float>(.pi * 0.45, 0, 0)
        rightArmPivot.addChildNode(axeNode)
        bodyPivot.addChildNode(rightArmPivot)

        // Left arm
        leftArmPivot.simdPosition = SIMD3<Float>(-1.02, 1.24, 0)
        let lArm = SCNNode(geometry: armGeo)
        lArm.simdPosition = SIMD3<Float>(0, -0.46, 0)
        leftArmPivot.addChildNode(lArm)
        bodyPivot.addChildNode(leftArmPivot)

        // Legs
        let legGeo = SCNCapsule(capRadius: 0.28, height: 1.15)
        legGeo.materials = [primaryMaterial]
        leftLegPivot.simdPosition = SIMD3<Float>(-0.42, 0.95, 0)
        let lLeg = SCNNode(geometry: legGeo)
        lLeg.simdPosition = SIMD3<Float>(0, -0.45, 0)
        leftLegPivot.addChildNode(lLeg)
        addChildNode(leftLegPivot)

        rightLegPivot.simdPosition = SIMD3<Float>(0.42, 0.95, 0)
        let rLeg = SCNNode(geometry: legGeo)
        rLeg.simdPosition = SIMD3<Float>(0, -0.45, 0)
        rightLegPivot.addChildNode(rLeg)
        addChildNode(rightLegPivot)

        // Ground slam telegraph ring
        warningRingNode.simdPosition = SIMD3<Float>(0, 0.08, 0.85)
        warningRingNode.opacity = 0.0
        addChildNode(warningRingNode)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func triggerHitFlash() {
        flashTimer = 0.09
    }

    func updateAnimation(time: Double, dt: Float, attackChargeProgress: Float, isFighting: Bool) {
        if flashTimer > 0 {
            flashTimer = max(0, flashTimer - dt)
            primaryMaterial.emission.contents = flashTimer > 0 ? UIColor.white.withAlphaComponent(0.65) : UIColor.black
        }

        if !isFighting {
            let breathe = Float(sin(time * 2.5)) * 0.06
            bodyPivot.simdPosition = SIMD3<Float>(0, 1.35 + breathe, 0)
            rightArmPivot.simdEulerAngles = SIMD3<Float>(-0.3 + Float(sin(time * 2.5)) * 0.08, 0, 0.12)
            leftArmPivot.simdEulerAngles = SIMD3<Float>(0.2 - Float(sin(time * 2.5)) * 0.08, 0, -0.12)
            warningRingNode.opacity = 0
            return
        }

        // Windup into slam
        let windup = max(0, min(1, attackChargeProgress))
        if windup > 0.60 {
            let p = (windup - 0.60) / 0.40
            rightArmPivot.simdEulerAngles = SIMD3<Float>(-0.3 - p * 1.9, 0, 0.1)
            leftArmPivot.simdEulerAngles = SIMD3<Float>(-0.2 - p * 1.2, 0, -0.1)
            bodyPivot.simdPosition = SIMD3<Float>(0, 1.35 + p * 0.25, 0)
            warningRingNode.opacity = CGFloat(p * 0.92)
            warningRingNode.simdScale = SIMD3<Float>(repeating: 0.45 + 0.55 * p)
        } else {
            let swing = Float(sin(time * 6.0)) * 0.24
            rightArmPivot.simdEulerAngles = SIMD3<Float>(swing - 0.2, 0, 0.12)
            leftArmPivot.simdEulerAngles = SIMD3<Float>(-swing, 0, -0.15)
            bodyPivot.simdPosition = SIMD3<Float>(0, 1.35 + Float(abs(cos(time * 6.0))) * 0.08, 0)
            warningRingNode.opacity = 0
        }
    }

    func playSlamSwing() {
        let down = SCNAction.rotateTo(x: 1.15, y: 0, z: 0.08, duration: 0.12)
        down.timingMode = .easeIn
        let back = SCNAction.rotateTo(x: -0.3, y: 0, z: 0.12, duration: 0.25)
        rightArmPivot.runAction(.sequence([down, back]))
    }

    func playDefeatCollapse() {
        warningRingNode.opacity = 0
        let fall = SCNAction.rotateTo(x: -.pi * 0.48, y: 0.3, z: 0, duration: 0.55)
        fall.timingMode = .easeIn
        let sink = SCNAction.moveBy(x: 0, y: -0.9, z: 0, duration: 0.55)
        let fade = SCNAction.fadeOut(duration: 0.4)
        runAction(.sequence([.group([fall, sink]), fade, .removeFromParentNode()]))
    }
}
