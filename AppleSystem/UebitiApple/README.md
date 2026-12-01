# UebitiApple

App iOS nativo do Uebiti (SwiftUI + SpriteKit + Game Center).

## Abrir no Xcode

```bash
open AppleSystem/UebitiApple/UebitiApple.xcodeproj
```

## Depois de abrir

1. Target **UebitiApple** → **Signing & Capabilities** → escolha seu **Team**.
2. Bundle ID: `com.jrcarreiro.uebiti`.
3. Capability **Game Center** já está no entitlements (`DEVELOPMENT_TEAM` vazio de propósito).
4. Rode no **Simulator** (iPhone).

## MVP jogável (esta branch)

- Menu → Jogar
- **Landscape only** — gira automaticamente ao iniciar (iPhone/iPad)
- Controles touch: ◀ ▶ + Pulo (safe area)
- Fase piloto: plataformas, 6 maçãs, 1 inimigo (stomp), GOAL no fim
- Texturas Pixel Adventure (Ninja Frog / Apple / AngryPig / terrain) via Asset Catalog
- Score / game over / fase completa
- Submit de high score via Game Center quando autenticado (`uebiti_high_score`)
- Achievement IDs stub no código (`uebiti_achieve_level_*`, `uebiti_achieve_apples_*`) — criar os mesmos IDs no ASC antes de reportar
- App Icon 1024: placeholder original em `Assets.xcassets/AppIcon.appiconset/` (não usa arte de packs)

Fontes PNG de gameplay: [`../GameAssets/`](../GameAssets/) (subset Pixel Adventure 1/2). itch anuncia CC0; **LICENSE ainda não vendored** — só testes locais até `ThirdPartyLicenses/` (ver README lá).

## Build Simulator

```bash
xcodebuild -project AppleSystem/UebitiApple/UebitiApple.xcodeproj \
  -scheme UebitiApple \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -quiet build
```

## Próximo

Mais frames/fases; configurar leaderboard/achievements no App Store Connect (checklist no Project store); vendorar evidência CC0 do Pixel Frog antes de App Store; trocar App Icon placeholder por arte final se necessário.
