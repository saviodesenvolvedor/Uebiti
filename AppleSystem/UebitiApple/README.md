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

Fontes PNG: [`../GameAssets/`](../GameAssets/) (subset; **licença Incerto** — só testes locais).

## Build Simulator

```bash
xcodebuild -project AppleSystem/UebitiApple/UebitiApple.xcodeproj \
  -scheme UebitiApple \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -quiet build
```

## Próximo

Mais frames/fases; leaderboards/achievements no App Store Connect; confirmar licenças antes de App Store.
