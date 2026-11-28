# HLFx Masters — Jeu Mobile iOS 3D (Count Masters-like)

Jeu d'arcade 3D natif pour iPhone (**Swift 5.9 + SceneKit / Metal + SwiftUI + AVFoundation + CoreHaptics**) inspiré de *Count Masters*, optimisé pour tourner à **60–120 FPS (ProMotion)** sur iOS 16.0+ (`arm64`).

---

## Fonctionnalités complètes du jeu

### Gameplay
- **Course automatique & contrôle tactile fluide** : déplacement latéral 1:1 au glissement du doigt (`UIPanGestureRecognizer`).
- **Portes multiplicatrices dynamiques** : `+10`, `+20`, `×2`, `×3`, `-8`, `÷2`, incluant des portes mobiles sur les niveaux avancés.
- **Recrutement et formation en essaim** : disposition en spirale phyllotactique autour du champion avec suivi élastique et animation de course synchronisée.
- **5 types d'obstacles 3D** : scies circulaires rotatives, marteaux-pendules suspendus, broyeurs coulissants, barils explosifs et passages étroits.
- **Combats contre vagues ennemies** : affrontements dynamiques au corps-à-corps avec étincelles, chocs et compteur d'armée en direct.
- **20 niveaux progressifs + Mode Infini** : 6 thèmes visuels (*Ciel Azur*, *Canyon Solaire*, *Citadelle Émeraude*, *Arène Cyber*, *Forge Volcanique*, *Bastion Royal*).
- **Combats de Boss** (niveaux 3, 6, 9, 12, 15, 18, 20 et paliers infinis) : *Goliath d'Acier*, *Seigneur Écarlate*, *Dreadnought Cyber*, *Roi d'Obsidienne*, avec barre de vie et onde de choc télégraphiée.
- **Escalier multiplicateur de fin de niveau** (`×1.5` à `×4.0`) et château d'arrivée.
- **Économie, Boutique & Récompenses** :
  - 4 améliorations évolutives jusqu'au niveau 15 (*Armée de départ*, *Force d'attaque*, *Armure Tactique*, *Revenus Pièces*).
  - 5 skins d'armée déblocables et appliqués en 3D en temps réel.
  - Bonus quotidien à série (7 jours), coffres de paliers tous les 5 niveaux et 8 succès avec récompenses.

### Modèles 3D, Textures & Audio inclus
- **9 modèles 3D `.obj`** (`Resources/Models/`) : casques spartiates, épées, boucliers, casque cornu et hache de Boss, lames de scie, marteau de guerre, pièces, porte de château.
- **Textures PNG** (`Resources/Textures/`) et **Icônes AppIcon iOS** (`Sources/App/Assets.xcassets`).
- **11 pistes WAV** (`Resources/Audio/`) : boucle musicale électronique `bgm_loop.wav` + 10 effets sonores polyphoniques + vibrations haptiques `CoreHaptics`.

---

## Compatibilité & Méthodes d'installation iOS

Le projet est configuré **sans aucune capability ou entitlement restreint** (`HLFxMasters.entitlements` vierge, cible unique sans App Extension) afin de garantir une compatibilité maximale avec :
- **TrollStore** (`HLFxMasters-trollstore-adhoc.ipa` signé `ldid -S` / ad-hoc ou `HLFxMasters-unsigned.ipa`)
- **ESign** (`HLFxMasters-unsigned.ipa` signé avec votre `.p12` + `.mobileprovision`)
- **AltStore / SideStore** (`HLFxMasters-unsigned.ipa`, 1 seul App ID utilisé)
- **Sideloadly** (`HLFxMasters-unsigned.ipa`)
- **Apple Configurator** (`.ipa` signé Ad-Hoc / Enterprise / Development via `./scripts/build_ipa.sh`)

---

## Personnaliser le Bundle Identifier

Sous Windows, macOS ou Linux (avec Python 3) :
```bash
python3 scripts/customize_bundle_id.py --bundle-id com.monnom.hlfxmasters --display-name "HLFx Masters"
```
Ou sur macOS/Linux :
```bash
./scripts/customize_bundle_id.sh com.monnom.hlfxmasters "HLFx Masters" 1.0.0
```

---

## Compiler le véritable fichier `.ipa` (macOS / GitHub Actions)

> **Note importante** : La compilation d'un binaire iOS `arm64` Mach-O (`.ipa`) exige **macOS avec Xcode** (le SDK `iphoneos` d'Apple n'existe pas sur Windows). Deux méthodes directes sont incluses :

### Option 1 — Compilation automatique gratuite via GitHub Actions (`macos-15`)
1. Poussez ce dossier sur un dépôt GitHub.
2. Ouvrez l'onglet **Actions** → **Build HLFx Masters iOS IPA** → **Run workflow** (vous pouvez y saisir votre `bundle_id` personnalisé directement).
3. Le workflow exécute les tests unitaires `HLFxMastersTests` sur simulateur iPhone, compile en `Release` pour `iphoneos` (`arm64`), puis génère l'artéfact **`HLFxMasters-IPAs`** contenant :
   - `HLFxMasters-unsigned.ipa` (AltStore, Sideloadly, ESign, TrollStore)
   - `HLFxMasters-trollstore-adhoc.ipa` (TrollStore)

### Option 2 — Compilation locale sur Mac avec Xcode 15.4+
```bash
# Sans certificat Apple (génère unsigned + ad-hoc TrollStore)
./scripts/package_unsigned_ipa.sh

# Avec votre compte Apple Developer (signé Ad-Hoc / Apple Configurator)
TEAM_ID=VOTRE_TEAM_ID EXPORT_METHOD=ad-hoc ./scripts/build_ipa.sh
```
Les fichiers `.ipa` sont générés dans `build/ipa/`.

---

## Vérification locale sur Windows
```bash
python scripts/verify_project.py
```
Ce script vérifie l'intégrité des modèles `.obj`, des textures `.png`, des icônes, des fichiers audio `.wav`, des fichiers `plist`/`xcscheme` et la cohérence complète du projet `HLFxMasters.xcodeproj`.
