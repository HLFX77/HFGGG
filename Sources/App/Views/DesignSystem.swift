import SwiftUI

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var rgb: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&rgb)
        let r = Double((rgb >> 16) & 0xFF) / 255.0
        let g = Double((rgb >> 8) & 0xFF) / 255.0
        let b = Double(rgb & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}

enum HLFxTheme {
    static let cyan = Color(hex: "#00E5FF")
    static let royal = Color(hex: "#1E88E5")
    static let gold = Color(hex: "#FFD740")
    static let emerald = Color(hex: "#00E676")
    static let crimson = Color(hex: "#FF3D57")
    static let surfaceDark = Color(red: 0.06, green: 0.10, blue: 0.20)
}

struct GlassPillCard<Content: View>: View {
    let cornerRadius: CGFloat
    @ViewBuilder let content: () -> Content

    init(cornerRadius: CGFloat = 20, @ViewBuilder content: @escaping () -> Content) {
        self.cornerRadius = cornerRadius
        self.content = content
    }

    var body: some View {
        content()
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .stroke(Color.white.opacity(0.22), lineWidth: 1.2)
                    )
            )
            .shadow(color: .black.opacity(0.28), radius: 12, y: 6)
    }
}

struct CoinBadgeView: View {
    let coins: Int

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "circle.fill")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color(hex: "#FFF176"), Color(hex: "#FFB300")],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay(
                    Text("H")
                        .font(.system(size: 9, weight: .black))
                        .foregroundColor(Color(hex: "#7A4F00"))
                )
            Text("\(coins)")
                .font(.system(size: 16, weight: .black, design: .rounded))
                .monospacedDigit()
                .foregroundColor(.white)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(
            Capsule()
                .fill(Color.black.opacity(0.42))
                .overlay(Capsule().stroke(HLFxTheme.gold.opacity(0.65), lineWidth: 1.3))
        )
    }
}
