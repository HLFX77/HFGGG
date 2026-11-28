import SceneKit
import UIKit

extension UIColor {
    convenience init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var rgb: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&rgb)
        let r, g, b: CGFloat
        if cleaned.count == 6 {
            r = CGFloat((rgb >> 16) & 0xFF) / 255.0
            g = CGFloat((rgb >> 8) & 0xFF) / 255.0
            b = CGFloat(rgb & 0xFF) / 255.0
        } else {
            r = 1; g = 1; b = 1
        }
        self.init(red: r, green: g, blue: b, alpha: 1.0)
    }
}

final class MaterialLibrary {
    static let shared = MaterialLibrary()

    private var textureCache: [String: UIImage] = [:]
    private var badgeImageCache: [String: UIImage] = [:]

    private init() {}

    func texture(named name: String) -> UIImage? {
        if let cached = textureCache[name] { return cached }
        let url = Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "Textures")
            ?? Bundle.main.url(forResource: name, withExtension: "png")
        if let url, let img = UIImage(contentsOfFile: url.path) {
            textureCache[name] = img
            return img
        }
        return nil
    }

    func makeGlossyMaterial(
        color: UIColor,
        metalness: CGFloat = 0.15,
        roughness: CGFloat = 0.35,
        emission: UIColor? = nil
    ) -> SCNMaterial {
        let mat = SCNMaterial()
        mat.lightingModel = .physicallyBased
        mat.diffuse.contents = color
        mat.metalness.contents = metalness
        mat.roughness.contents = roughness
        if let emission {
            mat.emission.contents = emission
        }
        return mat
    }

    func skyGradientImage(topHex: String, bottomHex: String) -> UIImage {
        let key = "sky_\(topHex)_\(bottomHex)"
        if let cached = badgeImageCache[key] { return cached }

        let size = CGSize(width: 64, height: 512)
        let renderer = UIGraphicsImageRenderer(size: size)
        let img = renderer.image { ctx in
            let colors = [UIColor(hex: topHex).cgColor, UIColor(hex: bottomHex).cgColor] as CFArray
            let space = CGColorSpaceCreateDeviceRGB()
            if let gradient = CGGradient(colorsSpace: space, colors: colors, locations: [0.0, 1.0]) {
                ctx.cgContext.drawLinearGradient(
                    gradient,
                    start: CGPoint(x: 0, y: 0),
                    end: CGPoint(x: 0, y: size.height),
                    options: []
                )
            }
        }
        badgeImageCache[key] = img
        return img
    }

    func gatePanelImage(text: String, positive: Bool) -> UIImage {
        let key = "gate_\(text)_\(positive)"
        if let cached = badgeImageCache[key] { return cached }

        let size = CGSize(width: 512, height: 320)
        let renderer = UIGraphicsImageRenderer(size: size)
        let img = renderer.image { ctx in
            let cg = ctx.cgContext
            let rect = CGRect(origin: .zero, size: size)

            let topColor = positive
                ? UIColor(red: 0.02, green: 0.72, blue: 0.98, alpha: 0.86)
                : UIColor(red: 0.94, green: 0.17, blue: 0.25, alpha: 0.86)
            let botColor = positive
                ? UIColor(red: 0.04, green: 0.42, blue: 0.92, alpha: 0.90)
                : UIColor(red: 0.65, green: 0.05, blue: 0.14, alpha: 0.90)

            let path = UIBezierPath(roundedRect: rect.insetBy(dx: 12, dy: 12), cornerRadius: 34)
            cg.saveGState()
            path.addClip()
            if let grad = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: [topColor.cgColor, botColor.cgColor] as CFArray,
                locations: [0, 1]
            ) {
                cg.drawLinearGradient(grad, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
            }
            cg.restoreGState()

            cg.setStrokeColor(UIColor.white.withAlphaComponent(0.92).cgColor)
            cg.setLineWidth(12)
            cg.addPath(path.cgPath)
            cg.strokePath()

            let shadow = NSShadow()
            shadow.shadowColor = UIColor.black.withAlphaComponent(0.55)
            shadow.shadowOffset = CGSize(width: 0, height: 6)
            shadow.shadowBlurRadius = 10

            let font = UIFont.systemFont(ofSize: 138, weight: .black)
            let attrs: [NSAttributedString.Key: Any] = [
                .font: font,
                .foregroundColor: UIColor.white,
                .shadow: shadow
            ]
            let attrStr = NSAttributedString(string: text, attributes: attrs)
            let textSize = attrStr.size()
            let drawRect = CGRect(
                x: (size.width - textSize.width) * 0.5,
                y: (size.height - textSize.height) * 0.5,
                width: textSize.width,
                height: textSize.height
            )
            attrStr.draw(in: drawRect)
        }
        badgeImageCache[key] = img
        return img
    }

    func counterBadgeImage(count: Int, backgroundColor: UIColor) -> UIImage {
        let key = "badge_\(count)_\(backgroundColor.description)"
        if let cached = badgeImageCache[key] { return cached }

        let size = CGSize(width: 240, height: 110)
        let renderer = UIGraphicsImageRenderer(size: size)
        let img = renderer.image { _ in
            let pill = UIBezierPath(roundedRect: CGRect(x: 8, y: 8, width: 224, height: 94), cornerRadius: 47)
            backgroundColor.setFill()
            pill.fill()
            UIColor.white.setStroke()
            pill.lineWidth = 8
            pill.stroke()

            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.monospacedDigitSystemFont(ofSize: 58, weight: .black),
                .foregroundColor: UIColor.white
            ]
            let str = NSAttributedString(string: "\(count)", attributes: attrs)
            let ts = str.size()
            str.draw(at: CGPoint(x: (size.width - ts.width) * 0.5, y: (size.height - ts.height) * 0.5))
        }
        if badgeImageCache.count > 120 {
            badgeImageCache.removeAll()
        }
        badgeImageCache[key] = img
        return img
    }

    func stairMultiplierImage(text: String, accent: UIColor) -> UIImage {
        let key = "stair_\(text)_\(accent.description)"
        if let cached = badgeImageCache[key] { return cached }

        let size = CGSize(width: 512, height: 160)
        let renderer = UIGraphicsImageRenderer(size: size)
        let img = renderer.image { _ in
            accent.setFill()
            UIRectFill(CGRect(origin: .zero, size: size))
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 82, weight: .black),
                .foregroundColor: UIColor.white
            ]
            let str = NSAttributedString(string: text, attributes: attrs)
            let ts = str.size()
            str.draw(at: CGPoint(x: (size.width - ts.width) * 0.5, y: (size.height - ts.height) * 0.5))
        }
        badgeImageCache[key] = img
        return img
    }
}
