import SceneKit
import UIKit

enum VFXFactory {
    static func spawnGateBurst(in parent: SCNNode, at position: SIMD3<Float>, positive: Bool) {
        let system = SCNParticleSystem()
        system.birthRate = 220
        system.emissionDuration = 0.14
        system.loops = false
        system.particleLifeSpan = 0.48
        system.particleSize = 0.14
        system.particleSizeVariation = 0.06
        system.particleVelocity = 6.5
        system.particleVelocityVariation = 2.5
        system.spreadingAngle = 70
        system.particleColor = positive ? UIColor(hex: "#00E5FF") : UIColor(hex: "#FF1744")
        system.particleColorVariation = SCNVector4(0.1, 0.1, 0.1, 0)
        system.blendMode = .additive
        system.isAffectedByGravity = false

        let holder = SCNNode()
        holder.simdPosition = position
        holder.addParticleSystem(system)
        parent.addChildNode(holder)
        holder.runAction(.sequence([.wait(duration: 0.8), .removeFromParentNode()]))
    }

    static func spawnPopPuff(in parent: SCNNode, at position: SIMD3<Float>, color: UIColor) {
        let system = SCNParticleSystem()
        system.birthRate = 90
        system.emissionDuration = 0.08
        system.loops = false
        system.particleLifeSpan = 0.35
        system.particleSize = 0.13
        system.particleVelocity = 4.2
        system.spreadingAngle = 140
        system.particleColor = color
        system.isAffectedByGravity = true
        system.acceleration = SCNVector3(0, -8, 0)

        let holder = SCNNode()
        holder.simdPosition = position
        holder.addParticleSystem(system)
        parent.addChildNode(holder)
        holder.runAction(.sequence([.wait(duration: 0.6), .removeFromParentNode()]))
    }

    static func spawnCoinSparkle(in parent: SCNNode, at position: SIMD3<Float>) {
        let system = SCNParticleSystem()
        system.birthRate = 110
        system.emissionDuration = 0.10
        system.loops = false
        system.particleLifeSpan = 0.35
        system.particleSize = 0.12
        system.particleVelocity = 4.5
        system.spreadingAngle = 120
        system.particleColor = UIColor(hex: "#FFD740")
        system.blendMode = .additive
        system.isAffectedByGravity = false

        let holder = SCNNode()
        holder.simdPosition = position
        holder.addParticleSystem(system)
        parent.addChildNode(holder)
        holder.runAction(.sequence([.wait(duration: 0.55), .removeFromParentNode()]))
    }

    static func spawnShockwaveRing(in parent: SCNNode, at position: SIMD3<Float>, maxRadius: Float, color: UIColor) {
        let torus = SCNTorus(ringRadius: 0.6, pipeRadius: 0.09)
        torus.materials = [
            MaterialLibrary.shared.makeGlossyMaterial(
                color: color,
                metalness: 0.1,
                roughness: 0.2,
                emission: color
            )
        ]
        let ring = SCNNode(geometry: torus)
        ring.simdPosition = position
        parent.addChildNode(ring)

        let scaleFactor = CGFloat(max(1.5, maxRadius / 0.6))
        let expand = SCNAction.scale(to: scaleFactor, duration: 0.36)
        expand.timingMode = .easeOut
        let fade = SCNAction.fadeOut(duration: 0.36)
        ring.runAction(.sequence([.group([expand, fade]), .removeFromParentNode()]))
    }

    static func spawnVictoryConfetti(in parent: SCNNode, at position: SIMD3<Float>) {
        let colors: [UIColor] = [
            UIColor(hex: "#00E5FF"),
            UIColor(hex: "#FFD740"),
            UIColor(hex: "#FF4081"),
            UIColor(hex: "#69F0AE")
        ]
        for col in colors {
            let sys = SCNParticleSystem()
            sys.birthRate = 120
            sys.emissionDuration = 0.6
            sys.loops = false
            sys.particleLifeSpan = 1.8
            sys.particleSize = 0.16
            sys.particleVelocity = 9.0
            sys.particleVelocityVariation = 4.0
            sys.spreadingAngle = 90
            sys.emissionDirection = SCNVector3(0, 1, 0)
            sys.particleColor = col
            sys.isAffectedByGravity = true
            sys.acceleration = SCNVector3(0, -7, 0)

            let holder = SCNNode()
            holder.simdPosition = position
            holder.addParticleSystem(sys)
            parent.addChildNode(holder)
            holder.runAction(.sequence([.wait(duration: 2.5), .removeFromParentNode()]))
        }
    }
}
