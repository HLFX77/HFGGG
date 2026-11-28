import SwiftUI

struct SettingsSheetView: View {
    @ObservedObject var coordinator: GameCoordinator
    @Environment(\.dismiss) private var dismiss
    @State private var confirmReset = false

    private var profile: PlayerProfile { coordinator.store.profile }

    var body: some View {
        NavigationStack {
            Form {
                Section("Audio & Retour Tactile") {
                    Toggle("Effets Sonores (SFX)", isOn: Binding(
                        get: { profile.soundEnabled },
                        set: { val in
                            coordinator.store.updateSettings(soundEnabled: val)
                            coordinator.syncAudioAndHaptics()
                        }
                    ))
                    Toggle("Musique Arcade", isOn: Binding(
                        get: { profile.musicEnabled },
                        set: { val in
                            coordinator.store.updateSettings(musicEnabled: val)
                            coordinator.syncAudioAndHaptics()
                        }
                    ))
                    Toggle("Vibrations Haptiques", isOn: Binding(
                        get: { profile.hapticsEnabled },
                        set: { val in
                            coordinator.store.updateSettings(hapticsEnabled: val)
                            coordinator.syncAudioAndHaptics()
                        }
                    ))
                }

                Section("Optimisation iPhone") {
                    Toggle("ProMotion 120 FPS", isOn: Binding(
                        get: { profile.highFrameRateEnabled },
                        set: { coordinator.store.updateSettings(highFrameRateEnabled: $0) }
                    ))
                    Toggle("Graphismes Haute Qualité", isOn: Binding(
                        get: { profile.highQualityGraphics },
                        set: { coordinator.store.updateSettings(highQualityGraphics: $0) }
                    ))
                }

                Section("Statistiques Joueur") {
                    LabeledContent("Niveaux terminés", value: "\(profile.levelsCompleted)")
                    LabeledContent("Meilleure armée", value: "\(profile.bestCrowdCount) soldats")
                    LabeledContent("Ennemis éliminés", value: "\(profile.totalEnemiesDefeated)")
                    LabeledContent("Boss vaincus", value: "\(profile.totalBossesDefeated)")
                }

                Section("Application") {
                    LabeledContent("Bundle ID", value: Bundle.main.bundleIdentifier ?? "com.hlfx.masters")
                    LabeledContent(
                        "Version",
                        value: (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "1.0.0"
                    )
                }

                Section {
                    Button(role: .destructive) {
                        confirmReset = true
                    } label: {
                        Text("Réinitialiser la progression")
                    }
                }
            }
            .navigationTitle("Paramètres")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("OK") { dismiss() }
                        .fontWeight(.bold)
                }
            }
            .alert("Réinitialiser toute la progression ?", isPresented: $confirmReset) {
                Button("Annuler", role: .cancel) {}
                Button("Réinitialiser", role: .destructive) {
                    coordinator.store.resetProgress()
                    coordinator.syncAudioAndHaptics()
                    coordinator.enterMenu()
                    dismiss()
                }
            } message: {
                Text("Vos pièces, améliorations, skins et niveaux débloqués seront remis à zéro.")
            }
        }
    }
}
