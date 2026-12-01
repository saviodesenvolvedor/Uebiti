# Third-party licenses (Uebiti)

This folder is the intended home for **vendored** license texts copied from the
original asset packs. Until those files are attached here, redistribution status
for each pack is documented in the Project inventory
(`docs/inventario-licencas-assets.md` in the Project store).

## Pixel Adventure 1 & 2 (Pixel Frog) — used by iOS `AppleSystem/GameAssets/`

| Field | Value |
|-------|-------|
| Author | Pixel Frog |
| Store pages (checked 2026-12-01, America/Sao_Paulo) | [Pixel Adventure](https://pixelfrog-assets.itch.io/pixel-adventure-1), [Pixel Adventure 2](https://pixelfrog-assets.itch.io/pixel-adventure-2) |
| License **advertised on itch** | Creative Commons Zero v1.0 Universal (CC0) — commercial use allowed; attribution not required |
| In this repo today | **No** `LICENSE` / `license.txt` from the download zip |

### Exact gaps

1. The Unity trees `Assets/Pixel Adventure 1` and `Assets/Pixel Adventure 2` ship **without** a license file.
2. `AppleSystem/GameAssets/` is a curated subset of those packs and also has **no** vendored license text.
3. This agent did **not** invent or paste a fake pack-specific LICENSE. itch page text is a public claim, not a substitute for the file that should live in-repo.

### Recommended human actions

1. Re-download both zips from the itch pages above (or open the copies you already bought/downloaded).
2. If the zip includes a license/readme, copy it here as e.g. `PixelAdventure1-LICENSE.txt` and `PixelAdventure2-LICENSE.txt`.
3. If the zip has no file, archive evidence of the itch “Asset license: Creative Commons Zero v1.0 Universal” line (screenshot or saved HTML) and optionally add the standard [CC0 1.0 legal code](https://creativecommons.org/publicdomain/zero/1.0/legalcode.txt) as `CC0-1.0.txt` plus a short `NOTICE` naming Pixel Frog / the itch URLs.
4. Only then treat App Store redistribution of those sprites as cleared.

## Other packs (still open)

Brackeys 2D Mega Pack, Cave Platformer Tileset, map Lboratorio, `alagard.ttf`, menu UI/audio (`Dolphin-esque - Godmode.mp3`) remain **Incerto** — see the Project inventory. They are **not** currently copied into `AppleSystem/GameAssets/`.
