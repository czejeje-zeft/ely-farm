# ELY FARM — native estate simulation

## Current native preview

Run `ElyFarm.cmd` on Windows, or open `native/project.godot` in Godot 4.8 and press F5 (Run Project, not F6/Run Current Scene). The current A124 native preview retains the A115 white facade, A122 physically lit far trees and A121R2 photographic sky. A124 adds compact input/Back routing, lazy low-tier vehicle visuals and the mask-only legacy grass owner; exact Windows headless New/Save/Continue and review CI gates passed. The current workflow is `native-playable-a124.yml`; A122 and older workflows are manual-only and pinned to historical source. Windows and Android test artifacts are available from [A124 exact review CI](https://github.com/czejeje-zeft/ely-farm/actions/runs/52453081375). Android physical-device performance, native full-estate FPS improvements and final photorealism are not established. New/Continue use the same current review world and separate save; historical test saves are not the current game.

## Archived Three.js masterplan viewer

A standalone Three.js WebGL masterplan recovered from the existing Verun Estate V5 source. The original 400 × 250 m plot, 6.3173 ha planting area, land-use data, 171 plant/hive sites, 206 animals, road and 20 m river remain unchanged. No update has been published to the original hosted Site.

### Run archived viewer locally
```sh
python -m http.server 8000 --directory dist
```
Open http://localhost:8000/. No build or package installation is needed for the web viewer; the Three.js modules and runtime assets are vendored. Select camera presets in the bottom navigation, orbit/zoom, switch labels and shadows, or open the existing 2D plan. WebGL is required for detailed assets; the fallback is schematic. The render-photo gallery deliberately shows **archived V5** images, not evidence of the new models.

## Integration
- On-demand models (one concurrent download on mobile, two desktop) use original V5 geometry as a fallback and activate near the selected view.
- LOD solar rack and straw bale replace actual corresponding farm triangles, not duplicate overlapping objects; original 18 rack and 72 bale positions maintained.
- Furnished L-shaped house V9 uses exact 207 m² footprint; embedded PBR texture resolution reduced to 768px (54,296,412 bytes; non-image GLB buffer views verified byte-identical). Original camera and placement retained. This is not a building-code approval.
- Seven personal vehicles, private garage, tractor, eight distinct botanical assets, four detailed greenhouse frames with original crop meshes and beds retained, and real grass tile detail in existing residential lawn.
- Original V5 fallback remains for all other assets, including livestock, terrain, water, feed stores and distant crops. Other asset lab models and effects exist separately and are not all integrated. This is an intermediate visual candidate, **not a completed hyperrealistic model or verified Android performance claim**.
- Large models can still stress mobile hardware; use the original view or turn off shadows if necessary.

## Checks
```sh
sh tests/smoke.sh
python tests/validate_upgrade.py
```
Smoke test runs original navigation and compatibility renderer through DOM stubs. The browser test uses Playwright and a Chromium executable (`CHROMIUM_PATH`), where available. See `qa/` for actual result status; no successful test is claimed without evidence.

## Credits
Original V5 credits: [dist/credits-v5.html](dist/credits-v5.html), [dist/models/v5/CREDITS.json](dist/models/v5/CREDITS.json). Upgrade licenses and attribution: [credits/SOURCES-BOTANICAL.md](credits/SOURCES-BOTANICAL.md) and the source records in [credits](credits/). Third-party assets retain their respective license; redistribution of ShareAlike derivatives follows the matching CC BY-SA license. Three.js is MIT.

## Deploy ke VPS

Lihat [panduan instalasi VPS](deploy/README.md). Installer `./deploy-vps.sh` menjalankan Nginx melalui Docker Compose dengan healthcheck dan endpoint versi.

## Lightweight laptop preview (V7–V9)
The default route uses the dedicated 14-file low-poly GLB set under `dist/models/preview-candidate/`. All original V5 and upgrade GLBs remain unchanged. Aerial detail is culled only at render time; all placement data and exact counts remain intact. Use **Detail penuh** or `?quality=high` for the original detailed rendering candidate (GPU-intensive). The light route is intentionally not a visual-quality final.

To rebuild only the preview derivatives:
```sh
npm install --no-save --no-package-lock @gltf-transform/core@4.5.1 @gltf-transform/extensions@4.5.1 @gltf-transform/functions@4.5.1 meshoptimizer@1.3.0 playwright@1.66.1
node tools/build-preview-lod.mjs
python tools/compress_preview_textures.py
```
The Python compressor needs Pillow. Start the local preview with `python -m http.server 8765 --bind 127.0.0.1 --directory dist`. To test actual WebGL, run `node tests/preview-performance.mjs`; report and screenshots are written to `qa/local-preview/`. The full-source GLBs are preserved for future high-fidelity asset work.

