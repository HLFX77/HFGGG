import Combine
import Foundation

@MainActor
final class GameCoordinator: ObservableObject, GameSceneControllerDelegate {
    enum ScreenState {
        case menu
        case playing
        case paused
        case result(RunResult)
    }

    enum ActiveSheet: String, Identifiable {
        case upgrades
        case skins
        case levels
        case rewards
        case settings

        var id: String { rawValue }
    }

    @Published var screenState: ScreenState = .menu
    @Published var activeSheet: ActiveSheet?
    @Published var hud = HUDStateSnapshot(
        squadCount: 1,
        progress: 0,
        coinsInRun: 0,
        bossHP: 0,
        bossMaxHP: 0,
        bossName: nil,
        floatingPopupText: nil,
        floatingPopupPositive: true,
        popupSequenceID: 0
    )
    @Published var hasInteractedInRun: Bool = false
    @Published var currentLevel: LevelDefinition

    let store: PlayerProfileStore
    let sceneController = GameSceneController()

    private var cancellables = Set<AnyCancellable>()

    init(store: PlayerProfileStore = PlayerProfileStore()) {
        self.store = store
        self.currentLevel = LevelCatalog.level(number: store.profile.selectedLevel)
        sceneController.delegate = self

        syncAudioAndHaptics()
        enterMenu()

        store.$profile
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)
    }

    func syncAudioAndHaptics() {
        SoundManager.shared.soundEnabled = store.profile.soundEnabled
        SoundManager.shared.musicEnabled = store.profile.musicEnabled
        HapticManager.shared.hapticsEnabled = store.profile.hapticsEnabled
        SoundManager.shared.startBGMIfNeeded()
    }

    func enterMenu() {
        screenState = .menu
        currentLevel = LevelCatalog.level(number: store.profile.selectedLevel)
        let skin = UpgradeSystem.skin(withID: store.profile.selectedSkinID)
        sceneController.enterMenuShowcase(skin: skin, theme: currentLevel.theme)
        SoundManager.shared.setBGMGameplayIntensity(false)
    }

    func startLevel(_ number: Int? = nil) {
        let target = number ?? store.profile.selectedLevel
        store.selectLevel(target)
        let def = LevelCatalog.level(number: target)
        currentLevel = def
        hasInteractedInRun = false
        screenState = .playing
        activeSheet = nil
        sceneController.startRun(level: def, profile: store.profile)
        SoundManager.shared.setBGMGameplayIntensity(true)
        SoundManager.shared.play(.buttonTap)
        HapticManager.shared.playButton()
    }

    func pauseGame() {
        guard case .playing = screenState else { return }
        sceneController.setPaused(true)
        screenState = .paused
        SoundManager.shared.play(.buttonTap)
    }

    func resumeGame() {
        guard case .paused = screenState else { return }
        sceneController.setPaused(false)
        screenState = .playing
        SoundManager.shared.play(.buttonTap)
    }

    func handleDragDelta(dxNormalized: Float) {
        if !hasInteractedInRun {
            hasInteractedInRun = true
        }
        sceneController.steerByNormalizedScreenDelta(dxNormalized)
    }

    func buyUpgrade(_ kind: UpgradeKind) {
        if store.buyUpgrade(kind) {
            SoundManager.shared.play(.upgradeBuy)
            HapticManager.shared.playGate(positive: true)
        }
    }

    func buyOrSelectSkin(_ skinID: String) {
        if store.buyOrSelectSkin(skinID) {
            SoundManager.shared.play(.upgradeBuy)
            HapticManager.shared.playButton()
            if case .menu = screenState {
                let skin = UpgradeSystem.skin(withID: store.profile.selectedSkinID)
                sceneController.enterMenuShowcase(skin: skin, theme: currentLevel.theme)
            }
        }
    }

    func claimDailyBonus() -> Int {
        let reward = store.claimDailyBonus()
        if reward > 0 {
            SoundManager.shared.play(.upgradeBuy)
            HapticManager.shared.playVictory()
        }
        return reward
    }

    // MARK: - GameSceneControllerDelegate

    nonisolated func gameSceneDidUpdateHUD(_ snapshot: HUDStateSnapshot) {
        Task { @MainActor [weak self] in
            self?.hud = snapshot
        }
    }

    nonisolated func gameSceneDidFinishRun(
        victory: Bool,
        peakCrowdCount: Int,
        survivingSoldiers: Int,
        enemiesDefeated: Int,
        bossDefeated: Bool,
        coinsCollected: Int
    ) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            let result = self.store.recordRunCompletion(
                levelNumber: self.currentLevel.number,
                victory: victory,
                peakCrowdCount: peakCrowdCount,
                survivingSoldiers: survivingSoldiers,
                enemiesDefeated: enemiesDefeated,
                bossDefeated: bossDefeated,
                coinsCollectedInRun: coinsCollected
            )
            self.screenState = .result(result)
            SoundManager.shared.setBGMGameplayIntensity(false)
        }
    }
}
