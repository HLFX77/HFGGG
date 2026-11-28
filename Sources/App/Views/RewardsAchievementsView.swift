import SwiftUI

struct RewardsAchievementsView: View {
    @ObservedObject var coordinator: GameCoordinator
    @Environment(\.dismiss) private var dismiss
    @State private var lastClaimedAmount: Int?

    private var profile: PlayerProfile { coordinator.store.profile }

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [Color(hex: "#0A1429"), Color(hex: "#14274E")],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 18) {
                        // Daily Reward Card
                        VStack(spacing: 12) {
                            HStack {
                                Image(systemName: "gift.fill")
                                    .font(.system(size: 26))
                                    .foregroundColor(HLFxTheme.gold)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Cadeau Quotidien")
                                        .font(.system(size: 18, weight: .black, design: .rounded))
                                        .foregroundColor(.white)
                                    Text("Série actuelle : \(profile.dailyStreak) jour(s)")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundColor(.white.opacity(0.75))
                                }
                                Spacer()
                            }

                            let canClaim = coordinator.store.canClaimDailyBonus()
                            Button {
                                let amt = coordinator.claimDailyBonus()
                                if amt > 0 {
                                    lastClaimedAmount = amt
                                }
                            } label: {
                                Text(
                                    canClaim
                                    ? "RÉCLAMER +\(100 + min(6, profile.dailyStreak) * 50) PIÈCES"
                                    : (lastClaimedAmount != nil ? "RÉCLAMÉ (+\(lastClaimedAmount!)) !" : "DÉJÀ RÉCLAMÉ AUJOURD'HUI")
                                )
                                .font(.system(size: 15, weight: .black, design: .rounded))
                                .foregroundColor(canClaim ? Color(hex: "#061529") : .white.opacity(0.6))
                                .frame(maxWidth: .infinity)
                                .frame(height: 48)
                                .background(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(canClaim ? HLFxTheme.gold : Color.white.opacity(0.12))
                                )
                            }
                            .disabled(!canClaim)
                        }
                        .padding(16)
                        .background(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .fill(Color.white.opacity(0.08))
                                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(HLFxTheme.gold.opacity(0.45), lineWidth: 1.2))
                        )

                        // Achievements
                        VStack(alignment: .leading, spacing: 10) {
                            Text("SUCCÈS")
                                .font(.system(size: 13, weight: .black))
                                .tracking(1.5)
                                .foregroundColor(.white.opacity(0.65))

                            ForEach(UpgradeSystem.achievements) { ach in
                                let unlocked = profile.claimedAchievements.contains(ach.id.rawValue)
                                HStack(spacing: 12) {
                                    ZStack {
                                        Circle()
                                            .fill(unlocked ? HLFxTheme.emerald.opacity(0.24) : Color.white.opacity(0.08))
                                            .frame(width: 46, height: 46)
                                        Image(systemName: ach.iconName)
                                            .font(.system(size: 19, weight: .bold))
                                            .foregroundColor(unlocked ? HLFxTheme.emerald : .white.opacity(0.45))
                                    }

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(ach.title)
                                            .font(.system(size: 15, weight: .black, design: .rounded))
                                            .foregroundColor(.white)
                                        Text(ach.description)
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundColor(.white.opacity(0.7))
                                    }

                                    Spacer()

                                    if unlocked {
                                        Image(systemName: "checkmark.seal.fill")
                                            .font(.system(size: 20))
                                            .foregroundColor(HLFxTheme.emerald)
                                    } else {
                                        Text("+\(ach.rewardCoins)")
                                            .font(.system(size: 13, weight: .black, design: .rounded))
                                            .foregroundColor(HLFxTheme.gold)
                                            .padding(.horizontal, 9)
                                            .padding(.vertical, 5)
                                            .background(Capsule().fill(Color.white.opacity(0.1)))
                                    }
                                }
                                .padding(12)
                                .background(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(Color.white.opacity(0.06))
                                )
                            }
                        }
                    }
                    .padding(18)
                }
            }
            .navigationTitle("Récompenses")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    CoinBadgeView(coins: profile.coins)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fermer") { dismiss() }
                        .fontWeight(.bold)
                }
            }
        }
    }
}
