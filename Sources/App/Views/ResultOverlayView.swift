import SwiftUI

struct ResultOverlayView: View {
    @ObservedObject var coordinator: GameCoordinator
    let result: RunResult

    var body: some View {
        ZStack {
            Color.black.opacity(0.68).ignoresSafeArea()

            GlassPillCard(cornerRadius: 28) {
                VStack(spacing: 16) {
                    if result.victory {
                        HStack(spacing: 10) {
                            ForEach(1...3, id: \.self) { idx in
                                Image(systemName: idx <= result.stars ? "star.fill" : "star")
                                    .font(.system(size: idx == 2 ? 36 : 28, weight: .bold))
                                    .foregroundColor(idx <= result.stars ? HLFxTheme.gold : .white.opacity(0.28))
                                    .offset(y: idx == 2 ? -6 : 0)
                            }
                        }

                        Text(result.bossDefeated ? "BOSS VAINCU !" : "NIVEAU TERMINÉ !")
                            .font(.system(size: 28, weight: .black, design: .rounded))
                            .foregroundStyle(
                                LinearGradient(colors: [.white, HLFxTheme.cyan], startPoint: .top, endPoint: .bottom)
                            )
                    } else {
                        Image(systemName: "xmark.shield.fill")
                            .font(.system(size: 48))
                            .foregroundColor(HLFxTheme.crimson)

                        Text("ARMÉE ANÉANTIE")
                            .font(.system(size: 26, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                    }

                    // Breakdown rows
                    VStack(spacing: 8) {
                        ResultStatRow(label: "Soldats survivants", value: "\(result.survivingSoldiers)")
                        ResultStatRow(label: "Ennemis éliminés", value: "\(result.enemiesDefeated)")
                        if result.victory {
                            ResultStatRow(
                                label: "Bonus d'arrivée",
                                value: String(format: "×%.1f", result.finishMultiplier)
                            )
                        }
                        if result.milestoneChestCoins > 0 {
                            ResultStatRow(label: "Coffre de Palier", value: "+\(result.milestoneChestCoins) 🪙", highlight: true)
                        }
                        ResultStatRow(
                            label: "Pièces gagnées",
                            value: "+\(result.totalCoinsEarned)",
                            highlight: true
                        )
                    }
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.black.opacity(0.35)))

                    if !result.newlyUnlockedAchievements.isEmpty {
                        VStack(spacing: 4) {
                            Text("SUCCÈS DÉBLOQUÉS !")
                                .font(.system(size: 11, weight: .black))
                                .foregroundColor(HLFxTheme.emerald)
                            ForEach(result.newlyUnlockedAchievements) { achID in
                                let def = UpgradeSystem.achievementDefinition(for: achID)
                                Text("🏆 \(def.title) (+\(def.rewardCoins) pièces)")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(.white)
                            }
                        }
                    }

                    // Primary CTA
                    Button {
                        if result.victory {
                            coordinator.startLevel(result.levelNumber + 1)
                        } else {
                            coordinator.startLevel(result.levelNumber)
                        }
                    } label: {
                        Text(result.victory ? "NIVEAU SUIVANT" : "RÉESSAYER")
                            .font(.system(size: 19, weight: .black, design: .rounded))
                            .foregroundColor(Color(hex: "#061529"))
                            .frame(maxWidth: .infinity)
                            .frame(height: 54)
                            .background(
                                LinearGradient(
                                    colors: result.victory
                                        ? [HLFxTheme.emerald, HLFxTheme.cyan]
                                        : [HLFxTheme.gold, Color(hex: "#FF9100")],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }

                    HStack(spacing: 12) {
                        Button {
                            coordinator.activeSheet = .upgrades
                        } label: {
                            Label("Améliorer", systemImage: "arrow.up.circle.fill")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 44)
                                .background(Color.white.opacity(0.14))
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }

                        Button {
                            coordinator.enterMenu()
                        } label: {
                            Label("Menu", systemImage: "house.fill")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 44)
                                .background(Color.white.opacity(0.14))
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                    }
                }
                .padding(24)
            }
            .padding(.horizontal, 26)
        }
    }
}

private struct ResultStatRow: View {
    let label: String
    let value: String
    var highlight: Bool = false

    var body: some View {
        HStack {
            Text(label)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.white.opacity(0.75))
            Spacer()
            Text(value)
                .font(.system(size: 15, weight: .black, design: .rounded))
                .monospacedDigit()
                .foregroundColor(highlight ? HLFxTheme.gold : .white)
        }
    }
}
