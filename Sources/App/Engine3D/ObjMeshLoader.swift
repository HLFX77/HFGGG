import Foundation
import SceneKit

final class ObjMeshLoader {
    static let shared = ObjMeshLoader()

    private var cache: [String: SCNGeometry] = [:]
    private let lock = NSLock()

    private init() {}

    func geometry(named name: String, fallback: () -> SCNGeometry) -> SCNGeometry {
        lock.lock()
        if let existing = cache[name] {
            lock.unlock()
            return (existing.copy() as? SCNGeometry) ?? existing
        }
        lock.unlock()

        let loaded = loadObj(named: name) ?? fallback()
        lock.lock()
        cache[name] = loaded
        lock.unlock()
        return (loaded.copy() as? SCNGeometry) ?? loaded
    }

    private func locateObjURL(named name: String) -> URL? {
        if let url = Bundle.main.url(forResource: name, withExtension: "obj", subdirectory: "Models") {
            return url
        }
        return Bundle.main.url(forResource: name, withExtension: "obj")
    }

    private func loadObj(named name: String) -> SCNGeometry? {
        guard let url = locateObjURL(named: name),
              let content = try? String(contentsOf: url, encoding: .utf8) else {
            return nil
        }

        var rawPos: [SIMD3<Float>] = []
        var rawUV: [SIMD2<Float>] = []
        var rawNorm: [SIMD3<Float>] = []

        var outPos: [SCNVector3] = []
        var outUV: [CGPoint] = []
        var outNorm: [SCNVector3] = []
        var indices: [Int32] = []

        struct FaceKey: Hashable {
            let v: Int
            let vt: Int
            let vn: Int
        }
        var vertexMap: [FaceKey: Int32] = [:]

        func resolveIndex(_ idx: Int, count: Int) -> Int {
            idx < 0 ? count + idx : idx - 1
        }

        for lineSub in content.split(whereSeparator: \.isNewline) {
            let line = lineSub.trimmingCharacters(in: .whitespaces)
            if line.isEmpty || line.hasPrefix("#") { continue }
            let parts = line.split(whereSeparator: \.isWhitespace)
            guard let tag = parts.first else { continue }

            switch tag {
            case "v" where parts.count >= 4:
                if let x = Float(parts[1]), let y = Float(parts[2]), let z = Float(parts[3]) {
                    rawPos.append(SIMD3(x, y, z))
                }
            case "vt" where parts.count >= 3:
                if let u = Float(parts[1]), let v = Float(parts[2]) {
                    rawUV.append(SIMD2(u, v))
                }
            case "vn" where parts.count >= 4:
                if let nx = Float(parts[1]), let ny = Float(parts[2]), let nz = Float(parts[3]) {
                    rawNorm.append(SIMD3(nx, ny, nz))
                }
            case "f" where parts.count >= 4:
                var polyIndices: [Int32] = []
                for token in parts.dropFirst() {
                    let comps = token.split(separator: "/", omittingEmptySubsequences: false)
                    let vi = comps.count > 0 ? (Int(comps[0]) ?? 1) : 1
                    let vti = comps.count > 1 && !comps[1].isEmpty ? (Int(comps[1]) ?? 0) : 0
                    let vni = comps.count > 2 && !comps[2].isEmpty ? (Int(comps[2]) ?? 0) : 0
                    let key = FaceKey(v: vi, vt: vti, vn: vni)

                    if let existingIdx = vertexMap[key] {
                        polyIndices.append(existingIdx)
                    } else {
                        let pIdx = resolveIndex(vi, count: rawPos.count)
                        let p = (pIdx >= 0 && pIdx < rawPos.count) ? rawPos[pIdx] : .zero

                        let uv: SIMD2<Float>
                        if vti != 0 {
                            let tIdx = resolveIndex(vti, count: rawUV.count)
                            uv = (tIdx >= 0 && tIdx < rawUV.count) ? rawUV[tIdx] : .zero
                        } else {
                            uv = .zero
                        }

                        let n: SIMD3<Float>
                        if vni != 0 {
                            let nIdx = resolveIndex(vni, count: rawNorm.count)
                            n = (nIdx >= 0 && nIdx < rawNorm.count) ? rawNorm[nIdx] : SIMD3(0, 1, 0)
                        } else {
                            n = SIMD3(0, 1, 0)
                        }

                        let newIdx = Int32(outPos.count)
                        outPos.append(SCNVector3(p.x, p.y, p.z))
                        outUV.append(CGPoint(x: CGFloat(uv.x), y: CGFloat(1.0 - uv.y)))
                        outNorm.append(SCNVector3(n.x, n.y, n.z))
                        vertexMap[key] = newIdx
                        polyIndices.append(newIdx)
                    }
                }
                for i in 1..<(polyIndices.count - 1) {
                    indices.append(polyIndices[0])
                    indices.append(polyIndices[i])
                    indices.append(polyIndices[i + 1])
                }
            default:
                break
            }
        }

        guard !outPos.isEmpty, !indices.isEmpty else { return nil }

        let vSource = SCNGeometrySource(vertices: outPos)
        let nSource = SCNGeometrySource(normals: outNorm)
        let uvSource = SCNGeometrySource(textureCoordinates: outUV)
        let element = SCNGeometryElement(indices: indices, primitiveType: .triangles)

        return SCNGeometry(sources: [vSource, nSource, uvSource], elements: [element])
    }
}
