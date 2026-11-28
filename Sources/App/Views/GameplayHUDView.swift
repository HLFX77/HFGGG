import SwiftUI

struct GameplayHUDView: View {
    @ObservedObject var coordinator: GameCoordinator
    let isPaused: Bool

    @State private var showPopup = false

    var body: some View {
        ZStack {
            VStack(spacing: 12) {
                // Top HUD Bar
                HStack(spacing: 12) {
                    Button {
                        coordinator.pauseGame()
                    } label: {
                        Image(systemName: "pause.fill")
                            .font(.system(size: 16, weight: .black))
                            .foregroundColor(.white)
                            .frame(width: 42, height: 42)
                            .background(Circle().fill(Color.black.opacity(0.45)))
                            .overlay(Circle().stroke(Color.white.opacity(0.24), lineWidth: 1.2))
                    }

                    // Progress Bar
                    VStack(spacing: 4) {
                        HStack {
                            Text("NIV. \(coordinator.currentLevel.number)")
                                .font(.system(size: 12, weight: .black, design: .rounded))
                                .foregroundColor(.white)
                            Spacer()
                            Text("\(coordinator.hud.squadCount) soldats")
                                .font(.system(size: 12, weight: .black, design: .rounded))
                                .monospacedDigit()
                                .foregroundColor(HLFxTheme.cyan)
                        }

                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(Color.black.opacity(0.45))
                                    .frame(height: 10)
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [HLFxTheme.cyan, HLFxTheme.emerald],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .frame(width: max(10, geo.size.width * CGFloat(coordinator.hud.progress)), height: 10)
                            }
                        }
                        .frame(height: 10)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Color.black.opacity(0.42))
                    )
                    .allowsHitTesting(false)

                    CoinBadgeView(coins: coordinator.store.profile.coins + coordinator.hud.coinsInRun)
                        .allowsHitTesting(false)
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)

                // Boss Health Bar when active
                if coordinator.hud.bossMaxHP > 0 && coordinator.hud.bossHP > 0 && coordinator.hud.progress > 0.72 {
                    VStack(spacing: 5) {
                        HStack {
                            Image(systemName: "crown.fill")
                                .foregroundColor(HLFxTheme.gold)
                            Text(coordinator.hud.bossName ?? "BOSS")
                                .font(.system(size: 14, weight: .black, design: .rounded))
                                .foregroundColor(.white)
                            Spacer()
                            Text("\(coordinator.hud.bossHP) / \(coordinator.hud.bossMaxHP)")
                                .font(.system(size: 12, weight: .bold))
                                .monospacedDigit()
                                .foregroundColor(.white.opacity(0.85))
                        }

                        GeometryReader { geo in
                            let ratio = Double(coordinator.hud.bossHP) / Double(max(1, coordinator.hud.bossMaxHP))
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.black.opacity(0.55))
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [Color(hex: "#FF5252"), Color(hex: "#FF1744")],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .frame(width: max(0, geo.size.width * CGFloat(ratio)))
                            }
                        }
                        .frame(height: 12)
                    }
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Color.black.opacity(0.52))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(HLFxTheme.crimson.opacity(0.65), lineWidth: 1.5)
                            )
                    )
                    .padding(.horizontal, 28)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .allowsHitTesting(false)
                }

                // Floating gate/combat feedback popup
                if showPopup, let text = coordinator.hud.floatingPopupText {
                    Text(text)
                        .font(.system(size: 24, weight: .black, design: .rounded))
                        .foregroundColor(coordinator.hud.floatingPopupPositive ? HLFxTheme.emerald : HLFxTheme.crimson)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(Color.black.opacity(0.58)))
                        .shadow(radius: 8)
                        .transition(.scale.combined(with: .opacity))
                        .allowsHitTesting(false)
                }

                Spacer()

                // Finger Swipe Tutorial Hint
                if !coordinator.hasInteractedInRun && !isPaused {
                    SwipeTutorialBadge()
                        .padding(.bottom, 48)
                }
            }

            if isPaused {
                PauseOverlayView(coordinator: coordinator)
            }
        }
        .onChange(of: coordinator.hud.popupSequenceID) { _ in
            withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                showPopup = true
            }
            let seq = coordinator.hud.popupSequenceID
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.85) {
                if coordinator.hud.popupSequenceID == seq {
                    withAnimation(.easeOut(duration: 0.25)) {
                        showPopup = false
                    }
                }
            }
        }
    }
}

private struct SwipeTutorialBadge: View {
    @State private var shift: CGFloat = -28

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "hand.point.up.left.fill")
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(.white)
                .offset(x: shift)
                .onAppear {
                    withAnimation(.easeInOut(duration: 0.85).repeatForever(autoreverses: true)) {
                        shift = 28
                    }
                }
            Text("GLISSEZ POUR DIRIGER L'ARMÉE")
                .font(.system(size: 13, weight: .black, design: .rounded))
                .foregroundColor(.white)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(Capsule().fill(Color.black.opacity(0.55)))
        .allowsHitTesting(false)
    }
}

private struct PauseOverlayView: View {
    @ObservedObject var coordinator: GameCoordinator

    var body: some View {
        ZStack {
            Color.black.opacity(0.62).ignoresSafeArea()

            GlassPillCard(cornerRadius: 26) {
                VStack(spacing: 16) {
                    Text("PAUSE")
                        .font(.system(size: 28, weight: .black, design: .rounded))
                        .foregroundColor(.white)

                    Text("Niveau \(coordinator.currentLevel.number) — \(coordinator.currentLevel.title)")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white.opacity(0.75))

                    Button {
                        coordinator.resumeGame()
                    } label: {
                        Label("REPRENDRE", systemImage: "play.fill")
                            .font(.system(size: 17, weight: .black, design: .rounded))
                            .foregroundColor(Color(hex: "#061529"))
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(LinearGradient(colors: [HLFxTheme.emerald, HLFxTheme.cyan], startPoint: .leading, endPoint: .trailing))
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }

                    Button {
                        coordinator.startLevel(coordinator.currentLevel.number)
                    } label: {
                        Label("RECOMMENCER", systemImage: "arrow.clockwise")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .background(Color.white.opacity(0.16))
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }

                    Button {
                        coordinator.enterMenu()
                    } label: {
                        Label("MENU PRINCIPAL", systemImage: "house.fill")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(.white.opacity(0.85))
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .background(Color.white.opacity(0.10))
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                }
                .padding(24)
            }
            .padding(.horizontal, 34)
        }
    }
}
