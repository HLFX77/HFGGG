import SwiftUI

@main
struct HLFxMastersApp: App {
    @StateObject private var coordinator = GameCoordinator()

    var body: some Scene {
        WindowGroup {
            RootGameView(coordinator: coordinator)
                .preferredColorScheme(.dark)
                .statusBarHidden(true)
        }
    }
}

struct RootGameView: View {
    @ObservedObject var coordinator: GameCoordinator

    var body: some View {
        ZStack {
            GameplayContainerView(coordinator: coordinator)
                .ignoresSafeArea()

            switch coordinator.screenState {
            case .menu:
                MainMenuView(coordinator: coordinator)
                    .transition(.opacity)

            case .playing:
                GameplayHUDView(coordinator: coordinator, isPaused: false)

            case .paused:
                GameplayHUDView(coordinator: coordinator, isPaused: true)

            case .result(let result):
                ResultOverlayView(coordinator: coordinator, result: result)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.82), value: coordinator.activeSheet?.id)
        .sheet(item: $coordinator.activeSheet) { sheet in
            switch sheet {
            case .upgrades:
                UpgradesShopView(coordinator: coordinator, initialTab: .upgrades)
            case .skins:
                UpgradesShopView(coordinator: coordinator, initialTab: .skins)
            case .levels:
                LevelSelectView(coordinator: coordinator)
            case .rewards:
                RewardsAchievementsView(coordinator: coordinator)
            case .settings:
                SettingsSheetView(coordinator: coordinator)
            }
        }
    }
}
