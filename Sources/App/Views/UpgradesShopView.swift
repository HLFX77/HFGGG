import SwiftUI

struct UpgradesShopView: View {
    enum Tab: String, CaseIterable {
        case upgrades = "Améliorations"
        case skins = "Skins"
    }

    @ObservedObject var coordinator: GameCoordinator
    @Environment(\.dismiss) private var dismiss
    @State private var selectedTab: Tab

    init(coordinator: GameCoordinator, initialTab: Tab = .upgrades) {
        self.coordinator = coordinator
        _selectedTab = State(initialValue: initialTab)
    }

    private var profile: PlayerProfile { coordinator.store.profile }

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [Color(hex: "#0A1429"), Color(hex: "#10284B")],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                VStack(spacing: 16) {
                    Picker("", selection: $selectedTab) {
                        ForEach(Tab.allCases, id: \.self) { tab in
                            Text(tab.rawValue).tag(tab)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 20)

                    ScrollView {
                        VStack(spacing: 12) {
                            if selectedTab == .upgrades {
                                ForEach(UpgradeKind.allCases) { kind in
                                    UpgradeRowCard(
                                        kind: kind,
                                        level: profile.level(for: kind),
                                        coins: profile.coins
                                    ) {
                                        coordinator.buyUpgrade(kind)
                                    }
                                }
                            } else {
                                ForEach(UpgradeSystem.skins) { skin in
                                    SkinRowCard(
                                        skin: skin,
                                        isUnlocked: profile.unlockedSkins.contains(skin.id),
                                        isSelected: profile.selectedSkinID == skin.id,
                                        coins: profile.coins
                                    ) {
                                        coordinator.buyOrSelectSkin(skin.id)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 28)
                    }
                }
                .padding(.top, 8)
            }
            .navigationTitle("Atelier HLFx")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    CoinBadgeView(coins: profile.coins)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fermer") {
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
        }
    }
}

private struct UpgradeRowCard: View {
    let kind: UpgradeKind
    let level: Int
    let coins: Int
    let onUpgrade: () -> Void

    private var isMax: Bool { level >= UpgradeSystem.maxLevel }
    private var cost: Int { UpgradeSystem.cost(for: kind, currentLevel: level) }
    private var canAfford: Bool { !isMax && coins >= cost }

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color(hex: kind.accentHex).opacity(0.22))
                    .frame(width: 54, height: 54)
                Image(systemName: kind.symbolName)
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(Color(hex: kind.accentHex))
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(kind.title)
                        .font(.system(size: 16, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                    Text("Niv.\(level)")
                        .font(.system(size: 11, weight: .black))
                        .foregroundColor(Color(hex: kind.accentHex))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color(hex: kind.accentHex).opacity(0.18)))
                }
                Text(kind.subtitle)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.white.opacity(0.72))
                    .lineLimit(2)
                Text("Actuel: \(UpgradeSystem.bonusDescription(for: kind, level: level))")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(HLFxTheme.cyan)
            }

            Spacer()

            Button(action: onUpgrade) {
                VStack(spacing: 2) {
                    if isMax {
                        Text("MAX")
                            .font(.system(size: 13, weight: .black))
                    } else {
                        Text("UP")
                            .font(.system(size: 11, weight: .black))
                        Text("\(cost)")
                            .font(.system(size: 14, weight: .black, design: .rounded))
                            .monospacedDigit()
                    }
                }
                .foregroundColor(canAfford ? Color(hex: "#061529") : .white.opacity(0.55))
                .frame(width: 72, height: 48)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(
                            isMax
                            ? Color.white.opacity(0.14)
                            : (canAfford ? HLFxTheme.gold : Color.white.opacity(0.12))
                        )
                )
            }
            .disabled(!canAfford)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.08))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.white.opacity(0.14), lineWidth: 1))
        )
    }
}

private struct SkinRowCard: View {
    let skin: SquadSkin
    let isUnlocked: Bool
    let isSelected: Bool
    let coins: Int
    let onTap: () -> Void

    private var canBuy: Bool { isUnlocked || coins >= skin.cost }

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: skin.primaryHex), Color(hex: skin.secondaryHex)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 52, height: 52)
                Image(systemName: "shield.fill")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(skin.name)
                    .font(.system(size: 16, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                Text(isSelected ? "Équipé" : (isUnlocked ? "Débloqué" : "\(skin.cost) pièces"))
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(isSelected ? HLFxTheme.emerald : HLFxTheme.gold)
            }

            Spacer()

            Button(action: onTap) {
                Text(isSelected ? "ACTIF" : (isUnlocked ? "ÉQUIPER" : "\(skin.cost)"))
                    .font(.system(size: 13, weight: .black, design: .rounded))
                    .foregroundColor(isSelected ? .white : (canBuy ? Color(hex: "#061529") : .white.opacity(0.5)))
                    .frame(width: 86, height: 42)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(
                                isSelected
                                ? HLFxTheme.emerald.opacity(0.35)
                                : (isUnlocked ? HLFxTheme.cyan : (canBuy ? HLFxTheme.gold : Color.white.opacity(0.12)))
                            )
                    )
            }
            .disabled(isSelected || !canBuy)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(isSelected ? HLFxTheme.cyan : Color.white.opacity(0.14), lineWidth: isSelected ? 2 : 1)
                )
        )
    }
}
