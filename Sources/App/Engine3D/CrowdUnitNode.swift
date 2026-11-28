import SceneKit
import UIKit

final class CrowdUnitSharedGeometry {
    static let shared = CrowdUnitSharedGeometry()

    let torsoGeo: SCNGeometry
    let headGeo: SCNGeometry
    let visorGeo: SCNGeometry
    let limbGeo: SCNGeometry
    let helmetGeo: SCNGeometry
    let swordGeo: SCNGeometry
    let shieldGeo: SCNGeometry

    private init() {
        let torso = SCNCapsule(capRadius: 0.17, height: 0.52)
        torso.radialSegmentCount = 12
        torso.heightSegmentCount = 2
        self.torsoGeo = torso

        let head = SCNSphere(radius: 0.16)
        head.segmentCount = 12
        self.headGeo = head

        let visor = SCNBox(width: 0.20, height: 0.06, length: 0.08, chamferRadius: 0.02)
        self.visorGeo = visor

        let limb = SCNCapsule(capRadius: 0.065, height: 0.34)
        limb.radialSegmentCount = 8
        self.limbGeo = limb

        self.helmetGeo = ObjMeshLoader.shared.geometry(named: "warrior_helmet") {
            let dome = SCNSphere(radius: 0.18)
            dome.segmentCount = 12
            return dome
        }
        self.swordGeo = ObjMeshLoader.shared.geometry(named: "warrior_sword") {
            SCNBox(width: 0.06, height: 0.52, length: 0.03, chamferRadius: 0.01)
        }
        self.shieldGeo = ObjMeshLoader.shared.geometry(named: "warrior_shield") {
            SCNBox(width: 0.24, height: 0.30, length: 0.05, chamferRadius: 0.02)
        }
    }
}

final class CrowdUnitNode: SCNNode {
    let isEnemy: Bool
    private let baseScale: Float

    private let bodyPivot = SCNNode()
    private let torsoNode: SCNNode
    private let headNode: SCNNode
    private let helmetNode: SCNNode
    private let visorNode: SCNNode
    private let leftArmPivot = SCNNode()
    private let rightArmPivot = SCNNode()
    private let leftLegPivot = SCNNode()
    private let rightLegPivot = SCNNode()
    private let swordNode: SCNNode
    private let shieldNode: SCNNode

    var localOffset: SIMD2<Float> = .zero
    var simPosition: SIMD2<Float> = .zero
    var animPhase: Double = 0
    var spawnPopTimer: Float = 0

    init(isEnemy: Bool, skin: SquadSkin? = nil, isLeader: Bool = false) {
        self.isEnemy = isEnemy
        self.baseScale = isLeader ? 1.18 : 1.0
        let geo = CrowdUnitSharedGeometry.shared

        torsoNode = SCNNode(geometry: geo.torsoGeo.copy() as? SCNGeometry)
        headNode = SCNNode(geometry: geo.headGeo.copy() as? SCNGeometry)
        helmetNode = SCNNode(geometry: geo.helmetGeo.copy() as? SCNGeometry)
        visorNode = SCNNode(geometry: geo.visorGeo.copy() as? SCNGeometry)
        swordNode = SCNNode(geometry: geo.swordGeo.copy() as? SCNGeometry)
        shieldNode = SCNNode(geometry: geo.shieldGeo.copy() as? SCNGeometry)

        super.init()

        self.simdScale = SIMD3<Float>(repeating: baseScale)

        bodyPivot.simdPosition = SIMD3<Float>(0, 0.44, 0)
        addChildNode(bodyPivot)

        torsoNode.simdPosition = SIMD3<Float>(0, 0.14, 0)
        torsoNode.castsShadow = true
        bodyPivot.addChildNode(torsoNode)

        headNode.simdPosition = SIMD3<Float>(0, 0.48, 0)
        headNode.castsShadow = true
        bodyPivot.addChildNode(headNode)

        helmetNode.simdPosition = SIMD3<Float>(0, 0.03, 0)
        helmetNode.simdScale = SIMD3<Float>(repeating: 0.72)
        headNode.addChildNode(helmetNode)

        visorNode.simdPosition = SIMD3<Float>(0, -0.01, -0.13)
        headNode.addChildNode(visorNode)

        // Arms
        leftArmPivot.simdPosition = SIMD3<Float>(-0.22, 0.25, 0)
        let leftArmMesh = SCNNode(geometry: geo.limbGeo.copy() as? SCNGeometry)
        leftArmMesh.simdPosition = SIMD3<Float>(0, -0.14, 0)
        leftArmPivot.addChildNode(leftArmMesh)
        shieldNode.simdPosition = SIMD3<Float>(-0.08, -0.18, -0.10)
        shieldNode.simdScale = SIMD3<Float>(repeating: 0.78)
        shieldNode.simdEulerAngles = SIMD3<Float>(0, .pi * 0.15, 0)
        leftArmPivot.addChildNode(shieldNode)
        bodyPivot.addChildNode(leftArmPivot)

        rightArmPivot.simdPosition = SIMD3<Float>(0.22, 0.25, 0)
        let rightArmMesh = SCNNode(geometry: geo.limbGeo.copy() as? SCNGeometry)
        rightArmMesh.simdPosition = SIMD3<Float>(0, -0.14, 0)
        rightArmPivot.addChildNode(rightArmMesh)
        swordNode.simdPosition = SIMD3<Float>(0.02, -0.26, -0.18)
        swordNode.simdScale = SIMD3<Float>(repeating: 0.72)
        swordNode.simdEulerAngles = SIMD3<Float>(-.pi * 0.35, 0, 0)
        rightArmPivot.addChildNode(swordNode)
        bodyPivot.addChildNode(rightArmPivot)

        // Legs
        leftLegPivot.simdPosition = SIMD3<Float>(-0.10, 0.28, 0)
        let leftLegMesh = SCNNode(geometry: geo.limbGeo.copy() as? SCNGeometry)
        leftLegMesh.simdPosition = SIMD3<Float>(0, -0.14, 0)
        leftLegPivot.addChildNode(leftLegMesh)
        addChildNode(leftLegPivot)

        rightLegPivot.simdPosition = SIMD3<Float>(0.10, 0.28, 0)
        let rightLegMesh = SCNNode(geometry: geo.limbGeo.copy() as? SCNGeometry)
        rightLegMesh.simdPosition = SIMD3<Float>(0, -0.14, 0)
        rightLegPivot.addChildNode(rightLegMesh)
        addChildNode(rightLegPivot)

        if isEnemy {
            // Enemies face +Z (toward incoming player)
            self.simdEulerAngles = SIMD3<Float>(0, .pi, 0)
            applyEnemyStyle()
        } else if let skin {
            applySkin(skin, isLeader: isLeader)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func applySkin(_ skin: SquadSkin, isLeader: Bool = false) {
        let primary = isLeader ? UIColor(hex: "#FFD54F") : UIColor(hex: skin.primaryHex)
        let secondary = isLeader ? UIColor(hex: "#FFF59D") : UIColor(hex: skin.secondaryHex)
        let visor = UIColor(hex: skin.visorHex)
        let weapon = UIColor(hex: skin.weaponHex)

        let bodyMat = MaterialLibrary.shared.makeGlossyMaterial(color: primary, metalness: 0.2, roughness: 0.32)
        let accentMat = MaterialLibrary.shared.makeGlossyMaterial(
            color: secondary,
            metalness: 0.35,
            roughness: 0.22,
            emission: secondary.withAlphaComponent(0.18)
        )
        let visorMat = MaterialLibrary.shared.makeGlossyMaterial(
            color: visor,
            metalness: 0.7,
            roughness: 0.15,
            emission: secondary.withAlphaComponent(0.45)
        )
        let weaponMat = MaterialLibrary.shared.makeGlossyMaterial(color: weapon, metalness: 0.85, roughness: 0.18)

        torsoNode.geometry?.materials = [bodyMat]
        headNode.geometry?.materials = [bodyMat]
        helmetNode.geometry?.materials = [accentMat]
        visorNode.geometry?.materials = [visorMat]
        swordNode.geometry?.materials = [weaponMat]
        shieldNode.geometry?.materials = [accentMat]
        if let leftLegMesh = leftLegPivot.childNodes.first?.geometry,
           let rightLegMesh = rightLegPivot.childNodes.first?.geometry,
           let leftArmMesh = leftArmPivot.childNodes.first?.geometry,
           let rightArmMesh = rightArmPivot.childNodes.first?.geometry {
            leftLegMesh.materials = [bodyMat]
            rightLegMesh.materials = [bodyMat]
            leftArmMesh.materials = [bodyMat]
            rightArmMesh.materials = [bodyMat]
        }
    }

    func applyEnemyStyle() {
        let primary = UIColor(hex: "#E53935")
        let secondary = UIColor(hex: "#FF7043")
        let visor = UIColor(hex: "#210606")
        let weapon = UIColor(hex: "#CFD8DC")

        let bodyMat = MaterialLibrary.shared.makeGlossyMaterial(color: primary, metalness: 0.2, roughness: 0.38)
        let accentMat = MaterialLibrary.shared.makeGlossyMaterial(color: secondary, metalness: 0.3, roughness: 0.28)
        let visorMat = MaterialLibrary.shared.makeGlossyMaterial(
            color: visor,
            metalness: 0.6,
            roughness: 0.2,
            emission: UIColor(hex: "#FFAB00").withAlphaComponent(0.6)
        )
        let weaponMat = MaterialLibrary.shared.makeGlossyMaterial(color: weapon, metalness: 0.8, roughness: 0.25)

        torsoNode.geometry?.materials = [bodyMat]
        headNode.geometry?.materials = [bodyMat]
        helmetNode.geometry?.materials = [accentMat]
        visorNode.geometry?.materials = [visorMat]
        swordNode.geometry?.materials = [weaponMat]
        shieldNode.geometry?.materials = [accentMat]
        if let leftLegMesh = leftLegPivot.childNodes.first?.geometry,
           let rightLegMesh = rightLegPivot.childNodes.first?.geometry,
           let leftArmMesh = leftArmPivot.childNodes.first?.geometry,
           let rightArmMesh = rightArmPivot.childNodes.first?.geometry {
            leftLegMesh.materials = [bodyMat]
            rightLegMesh.materials = [bodyMat]
            leftArmMesh.materials = [bodyMat]
            rightArmMesh.materials = [bodyMat]
        }
    }

    func animateRun(time: Double, leanX: Float) {
        let t = time * 13.5 + animPhase
        let swing = Float(sin(t)) * 0.72
        let bounce = Float(abs(cos(t))) * 0.08

        leftLegPivot.simdEulerAngles = SIMD3<Float>(swing, 0, 0)
        rightLegPivot.simdEulerAngles = SIMD3<Float>(-swing, 0, 0)
        leftArmPivot.simdEulerAngles = SIMD3<Float>(-swing * 0.65, 0, 0)
        rightArmPivot.simdEulerAngles = SIMD3<Float>(swing * 0.70, 0, 0)

        bodyPivot.simdPosition = SIMD3<Float>(0, 0.44 + bounce, 0)
        bodyPivot.simdEulerAngles = SIMD3<Float>(0.10, 0, -leanX * 0.18)

        if spawnPopTimer > 0 {
            let s = baseScale * (1.0 + sin(spawnPopTimer * .pi) * 0.28)
            self.simdScale = SIMD3<Float>(repeating: s)
        } else if self.simdScale.x != baseScale {
            self.simdScale = SIMD3<Float>(repeating: baseScale)
        }
    }

    func animateAttack(time: Double) {
        let t = time * 18.0 + animPhase
        let chop = Float(sin(t)) * 0.95
        rightArmPivot.simdEulerAngles = SIMD3<Float>(-0.6 + chop, 0, -0.25)
        leftArmPivot.simdEulerAngles = SIMD3<Float>(-0.4, 0.3, 0.2)
        leftLegPivot.simdEulerAngles = SIMD3<Float>(chop * 0.45, 0, 0)
        rightLegPivot.simdEulerAngles = SIMD3<Float>(-chop * 0.45, 0, 0)
        bodyPivot.simdEulerAngles = SIMD3<Float>(0.18, Float(cos(t * 0.5)) * 0.14, 0)
    }

    func animateVictory(time: Double) {
        let t = time * 8.0 + animPhase
        let jump = max(0, Float(sin(t))) * 0.34
        bodyPivot.simdPosition = SIMD3<Float>(0, 0.44 + jump, 0)
        rightArmPivot.simdEulerAngles = SIMD3<Float>(-2.4 + Float(sin(t * 2)) * 0.25, 0, -0.3)
        leftArmPivot.simdEulerAngles = SIMD3<Float>(-2.2 + Float(cos(t * 2)) * 0.25, 0, 0.3)
        leftLegPivot.simdEulerAngles = .zero
        rightLegPivot.simdEulerAngles = .zero
        bodyPivot.simdEulerAngles = .zero
    }
}
