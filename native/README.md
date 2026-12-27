# Ely Farm Native (A01 asset lab)
Godot 4.8 stable, GDScript, GL Compatibility renderer. This is the first runnable **native asset inspection application**, not the integrated estate game. The masterplan web viewer stays intact.

- Windows: use `ElyFarm-AssetLab.cmd` on the connected development machine, or the exported EXE artifact once CI completes.
- Android: debug arm64 APK is the target; real-device validation remains separate from the desktop GPU tests.
- WASD + mouse (click the scene to capture, Esc releases); left touch drag for movement and right touch drag for camera. Ground/Macro/Overview presets; Mobile/Detail quality button.
- Terrain: source photographic PBR lawn/soil albedo, normal and roughness maps; blended edge and subtle procedural geometry relief.
- Grass: Poly Haven **grass_bermuda_01**, Rico Cilliers, CC0 (existing source; packed positions, normals, UVs and alpha atlas). Nearby full mesh, distant atlas cards, aerial subpixel culling, alpha padding preserving source silhouette. Procedural blade sample retained as fallback. The visible scan still needs denser coherent lawn coverage, better shading/material balance and real mobile tests before acceptance. Do NOT integrate as finalized hyperrealistic asset.

## Rebuild
```sh
python -m pip install Pillow
python tools/stage-native-assets.py
godot --headless --path native --editor --import --quit
python tools/stage-native-assets.py    # enable texture mipmaps and alpha coverage
godot --headless --path native --editor --import --quit
godot --headless --path native -- --smoke
godot --path native -- --qa
```
The QA argument captures real native GPU screenshots in `qa/native-lab`; normal app run does not write screenshots. Source data and original GLBs/textures remain in the existing repo. Generated native assets and editor cache are excluded from Git. Debug export presets cover Windows x64 and Android arm64, and do not require internet permission in the Android app.

