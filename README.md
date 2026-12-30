# Suncrest Drive (Open Source)

**Latest Release: [v1.1.2](https://github.com/honeredgoatarhaan-pixel/suncrest-drive/releases/tag/v1.1.2)** (previous: [v1.1.1](https://github.com/honeredgoatarhaan-pixel/suncrest-drive/releases/tag/v1.1.1))

Open-source Godot 4.7.2 3D open-world driving & city exploration game featuring **New York** (230 enterable multi-floor buildings), **Tokyo — Shibuya Crossing**, procedural PBR materials built with **Material Maker 1.3**, GTA-style living NPCs, bank vault heists, flashing police pursuits, and a multi-layer GPU nitro afterburner rig.

## Downloads (v1.1.2)
- **Windows (PC)**: [SuncrestDrive-Windows-v1.1.2.zip](https://github.com/honeredgoatarhaan-pixel/suncrest-drive/releases/download/v1.1.2/SuncrestDrive-Windows-v1.1.2.zip) (63.50 MB)
- **Android (APK)**: [SuncrestDrive-v1.1.2.apk](https://github.com/honeredgoatarhaan-pixel/suncrest-drive/releases/download/v1.1.2/SuncrestDrive-v1.1.2.apk) (52.01 MB)
- **Patch Pack (PC auto-update)**: [SuncrestDrive.pck](https://github.com/honeredgoatarhaan-pixel/suncrest-drive/releases/download/v1.1.2/SuncrestDrive.pck) (28.60 MB)

## Security & Privacy
- **Zero hardcoded API keys, tokens, passwords, keystores, or credentials.**
- **Zero admin panel or hidden backdoors.**
- The optional Google Maps loader defaults to free **OpenStreetMap + Open-Meteo** (no key required); if a contributor wants Google Maps Platform locally, they supply their own `GOOGLE_MAPS_API_KEY` environment variable or type it into the masked in-game input.
- Pre-compiled native third-party plugin binaries (Terrain3D / Effekseer) are not committed; the project includes a built-in zero-plugin fallback and runs directly in Godot 4.7.2.

## Build From Source
1. Install **Godot 4.7.2** (Compatibility / GLES3 renderer).
2. Open `project.godot` in Godot and let assets import.
3. Run (`F5`) or export using `export_presets.cfg` (Windows / Android).

## Procedural Materials & Credits
- Procedural PBR `.ptex` source graphs in `assets/materials/ptex/` were exported via [Material Maker](https://github.com/RodZill4/material-maker) (1.3).
- Creator: **Arhaan** ([@arhaan.the.hounered.one](https://www.instagram.com/arhaan.the.hounered.one/))
- License: **MIT** (see [LICENSE](LICENSE))