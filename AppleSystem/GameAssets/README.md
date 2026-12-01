# GameAssets (curated)

Subset of Unity `Assets/` art copied for the native iOS SpriteKit MVP.

## Provenance

| Folder | Source pack | Unity path / motif |
|--------|-------------|--------------------|
| `Player/` | **Pixel Adventure 1** (Pixel Frog) | Main Characters · Ninja Frog |
| `Items/` | **Pixel Adventure 1** | Items · Fruits / Apple |
| `Enemies/` | **Pixel Adventure 2** (Pixel Frog) | AngryPig idle/walk |
| `Terrain/` | **Pixel Adventure 1** | Terrain (Sliced + cropped tiles) |
| `Background/` | **Pixel Adventure 1** | Background |

Store pages (public):

- https://pixelfrog-assets.itch.io/pixel-adventure-1
- https://pixelfrog-assets.itch.io/pixel-adventure-2

On those pages (checked **2026-12-01**, America/Sao_Paulo) Pixel Frog lists **Asset license: Creative Commons Zero v1.0 Universal (CC0)**.

## License status for shipping

**Not cleared in-repo yet.**

- itch advertises CC0; that is documented provenance, **not** a vendored license file.
- Neither the Unity pack folders nor this directory contain `LICENSE` / `license.txt`.
- See repo `ThirdPartyLicenses/README.md` and Project `docs/inventario-licencas-assets.md` for exact gaps and human next steps.
- **OK for local Simulator / learning builds.** Do **not** treat App Store redistribution as approved until a human vendors the license evidence.

Images are also registered in `UebitiApple/Assets.xcassets` for `SKTexture(imageNamed:)`.

## App Icon

The iOS App Icon is **not** derived from these sprites (third-party IP until license is vendored). It is an original Uebiti geometric placeholder under `Assets.xcassets/AppIcon.appiconset/`.
