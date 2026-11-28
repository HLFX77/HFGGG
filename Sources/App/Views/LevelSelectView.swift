import SwiftUI

struct LevelSelectView: View {
    @ObservedObject var coordinator: GameCoordinator
    @Environment(\.dismiss) private var dismiss

    private var profile: PlayerProfile { coordinator.store.profile }
    private var maxDisplayedLevel: Int {
        max(LevelCatalog.curatedCount, profile.highestUnlockedLevel + 2)
    }

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [Color(hex: "#0A1429"), Color(hex: "#12294D")],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                ScrollView {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(1...maxDisplayedLevel, id: \.self) { num in
                            let def = LevelCatalog.level(number: num)
                            let unlocked = num <= profile.highestUnlockedLevel
                            let selected = num == profile.selectedLevel

                            Button {
                                guard unlocked else { return }
                                coordinator.startLevel(num)
                                dismiss()
                            } label: {
                                VStack(spacing: 6) {
                                    HStack {
                                        if def.isBossLevel {
                                            Image(systemName: "crown.fill")
                                                .font(.system(size: 12, weight: .bold))
                                                .foregroundColor(HLFxTheme.gold)
                                        }
                                        Spacer()
                                        if !unlocked {
                                            Image(systemName: "lock.fill")
                                                .font(.system(size: 12))
                                                .foregroundColor(.white.opacity(0.45))
                                        } else if num < profile.highestUnlockedLevel {
                                            Image(systemName: "checkmark.circle.fill")
                                                .font(.system(size: 13))
                                                .foregroundColor(HLFxTheme.emerald)
                                        }
                                    }

                                    Text("\(num)")
                                        .font(.system(size: 26, weight: .black, design: .rounded))
                                        .foregroundColor(unlocked ? .white : .white.opacity(0.35))

                                    Text(def.isBossLevel ? "BOSS" : def.theme.displayName)
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundColor(def.isBossLevel ? HLFxTheme.gold : .white.opacity(0.72))
                                        .lineLimit(1)
                                }
                                .padding(12)
                                .frame(height: 102)
                                .background(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(
                                            unlocked
                                            ? Color(hex: def.theme.skyTopHex).opacity(0.55)
                                            : Color.white.opacity(0.05)
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                                .stroke(
                                                    selected ? HLFxTheme.cyan : (def.isBossLevel && unlocked ? HLFxTheme.gold.opacity(0.6) : Color.white.opacity(0.14)),
                                                    lineWidth: selected ? 2.5 : 1
                                                )
                                        )
                                )
                            }
                            .disabled(!unlocked)
                        }
                    }
                    .padding(18)
                }
            }
            .navigationTitle("Sélection du Niveau")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fermer") { dismiss() }
                        .fontWeight(.bold)
                }
            }
        }
    }
}
