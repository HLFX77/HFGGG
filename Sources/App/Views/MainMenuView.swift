import SwiftUI

struct MainMenuView: View {
    @ObservedObject var coordinator: GameCoordinator
    @State private var pulsePlay = false

    private var profile: PlayerProfile { coordinator.store.profile }

    var body: some View {
        VStack(spacing: 0) {
            // Top Bar
            HStack {
                CoinBadgeView(coins: profile.coins)
                Spacer()
                Button {
                    SoundManager.shared.play(.buttonTap)
                    coordinator.activeSheet = .settings
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 19, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(Color.black.opacity(0.42)))
                        .overlay(Circle().stroke(Color.white.opacity(0.22), lineWidth: 1.2))
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)

            // Title Branding
            VStack(spacing: 6) {
                Text("HLFx")
                    .font(.system(size: 54, weight: .black, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.white, HLFxTheme.cyan],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .shadow(color: HLFxTheme.cyan.opacity(0.55), radius: 14, y: 4)

                Text("MASTERS")
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .tracking(8)
                    .foregroundColor(HLFxTheme.gold)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.black.opacity(0.42)))
            }
            .padding(.top, 16)

            // Current Level Banner
            GlassPillCard(cornerRadius: 18) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(
                                coordinator.currentLevel.isBossLevel
                                ? HLFxTheme.crimson.opacity(0.28)
                                : HLFxTheme.cyan.opacity(0.24)
                            )
                            .frame(width: 44, height: 44)
                        Image(systemName: coordinator.currentLevel.isBossLevel ? "crown.fill" : "flag.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(coordinator.currentLevel.isBossLevel ? HLFxTheme.gold : HLFxTheme.cyan)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text("NIVEAU \(coordinator.currentLevel.number)")
                                .font(.system(size: 15, weight: .black, design: .rounded))
                                .foregroundColor(.white)
                            if coordinator.currentLevel.isBossLevel {
                                Text("BOSS")
                                    .font(.system(size: 10, weight: .black))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(HLFxTheme.crimson))
                            }
                        }
                        Text("\(coordinator.currentLevel.title) • \(coordinator.currentLevel.theme.displayName)")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.white.opacity(0.75))
                    }
                    Spacer()
                    Button {
                        SoundManager.shared.play(.buttonTap)
                        coordinator.activeSheet = .levels
                    } label: {
                        Text("CHOISIR")
                            .font(.system(size: 11, weight: .black))
                            .foregroundColor(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(Color.white.opacity(0.18)))
                    }
                }
                .padding(12)
            }
            .padding(.horizontal, 20)
            .padding(.top, 14)

            Spacer()

            // Quick Stat Badges above Play
            HStack(spacing: 12) {
                MiniStatChip(
                    icon: "person.3.fill",
                    label: "Départ: \(UpgradeSystem.startingSoldiers(level: profile.level(for: .startingSoldiers)))"
                )
                MiniStatChip(
                    icon: "bolt.fill",
                    label: "Record: \(profile.bestCrowdCount)"
                )
                MiniStatChip(
                    icon: "crown.fill",
                    label: "Boss: \(profile.totalBossesDefeated)"
                )
            }
            .padding(.bottom, 16)

            // Play CTA
            Button {
                coordinator.startLevel()
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 22, weight: .black))
                    Text("JOUER")
                        .font(.system(size: 26, weight: .black, design: .rounded))
                        .tracking(2)
                }
                .foregroundColor(Color(hex: "#061529"))
                .frame(maxWidth: .infinity)
                .frame(height: 64)
                .background(
                    LinearGradient(
                        colors: [Color(hex: "#69F0AE"), HLFxTheme.cyan],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(Color.white.opacity(0.65), lineWidth: 1.5)
                )
                .shadow(color: HLFxTheme.cyan.opacity(0.55), radius: 18, y: 8)
                .scaleEffect(pulsePlay ? 1.03 : 0.99)
            }
            .padding(.horizontal, 28)
            .padding(.bottom, 18)
            .onAppear {
                withAnimation(.easeInOut(duration: 1.05).repeatForever(autoreverses: true)) {
                    pulsePlay = true
                }
            }

            // Bottom Dock
            HStack(spacing: 10) {
                MenuDockButton(
                    icon: "arrow.up.circle.fill",
                    title: "Améliorer",
                    badgeDot: canAffordAnyUpgrade
                ) {
                    coordinator.activeSheet = .upgrades
                }
                MenuDockButton(
                    icon: "paintpalette.fill",
                    title: "Skins",
                    badgeDot: false
                ) {
                    coordinator.activeSheet = .skins
                }
                MenuDockButton(
                    icon: "map.fill",
                    title: "Niveaux",
                    badgeDot: false
                ) {
                    coordinator.activeSheet = .levels
                }
                MenuDockButton(
                    icon: "gift.fill",
                    title: "Bonus",
                    badgeDot: coordinator.store.canClaimDailyBonus()
                ) {
                    coordinator.activeSheet = .rewards
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
    }

    private var canAffordAnyUpgrade: Bool {
        UpgradeKind.allCases.contains { kind in
            let lvl = profile.level(for: kind)
            return lvl < UpgradeSystem.maxLevel && profile.coins >= UpgradeSystem.cost(for: kind, currentLevel: lvl)
        }
    }
}

private struct MiniStatChip: View {
    let icon: String
    let label: String

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(HLFxTheme.cyan)
            Text(label)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundColor(.white)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Capsule().fill(Color.black.opacity(0.42)))
    }
}

private struct MenuDockButton: View {
    let icon: String
    let title: String
    let badgeDot: Bool
    let action: () -> Void

    var body: some View {
        Button {
            SoundManager.shared.play(.buttonTap)
            HapticManager.shared.playButton()
            action()
        } label: {
            ZStack(alignment: .topTrailing) {
                VStack(spacing: 5) {
                    Image(systemName: icon)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.white)
                    Text(title)
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundColor(.white.opacity(0.92))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color.black.opacity(0.45))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(Color.white.opacity(0.2), lineWidth: 1)
                        )
                )

                if badgeDot {
                    Circle()
                        .fill(HLFxTheme.crimson)
                        .frame(width: 10, height: 10)
                        .overlay(Circle().stroke(Color.white, lineWidth: 1.5))
                        .offset(x: -6, y: 6)
                }
            }
        }
    }
}
