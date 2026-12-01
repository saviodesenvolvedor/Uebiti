# UebitiApple

Scaffold iOS do Uebiti (SwiftUI + SpriteKit + Game Center).

## Abrir no Xcode

```bash
open AppleSystem/UebitiApple/UebitiApple.xcodeproj
```

Ou no Finder: `AppleSystem/UebitiApple/UebitiApple.xcodeproj`.

## Depois de abrir

1. Selecione o target **UebitiApple**.
2. Em **Signing & Capabilities**, escolha seu **Team** (Apple ID / Developer Program).
3. Confirme o Bundle ID: `com.jrcarreiro.uebiti`.
4. Confirme a capability **Game Center** (já no entitlements).
5. Rode no **Simulator** (iPhone) ou device.

## O que já vem

- App SwiftUI com `SpriteView`
- Cena mínima jogável (mover / pular / score stub)
- `GameCenterManager` (auth + submit de high score)
- Entitlement `com.apple.developer.game-center`

## Próximo

Portar fases/assets do Unity e configurar leaderboard/achievements no App Store Connect / GameKit Bundle.
