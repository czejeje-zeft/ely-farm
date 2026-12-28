# A103 durable import proposal (not applied)

## Verified native result, scope

Actual native R3.1 + A99 full estate: 1024×576 output, fixed viewport scale .8, same source weather/pose across each variant, 16 frame measurements. Source-image A/B candidate generated only lower mip levels from exact original decoded pixels. House mip-only improves noisy plaster, wood flooring, counter marble. Road all-map mip filtering suppresses alias noise but is visually too smooth/paint-like; MSAA2 improves some geometry edges but costs Eco performance. No hyperreal or Android performance claim.

Native evidence: `native/proof.json` and genuine screenshots in this folder. Matched baseline repeats retained.

Accepted exact house texture paths **only** under `res://assets/generated/house-a15/materials/`:

- `white_plaster_02/{clean-plaster,nor_gl,rough}.jpg`
- `wood_floor/{diffuse,nor_gl,rough,ao}.jpg`
- `marble_01/{diffuse,nor_gl,rough,ao}.jpg`

11 images. No texture source edits. Marble/wood/plaster material values remain as A55/R3.1. Existing timber and stoneface already have mips. Fabric/linen not separately close-reviewed. Road mip appearance is a different design issue; do not change road import policy in this patch.

## Why editing the current .import sidecars is not durable

`native/assets/generated/` and `native/.godot/` are ignored. `tools/stage-native-assets.py` reads tracked source images from `assets/source-house-a15/materials/` and verifies SHA256 against tracked `manifest.json` before copying. At the A15 material block (~420–438), no mip tuning exists. On first clean import Godot generates .import metadata. CI already stages → Godot import → stages → Godot import. Hook the narrow policy at the end of A15 source staging; missing metadata is allowed only on first staging. The second staging sets the .import parameters, second import materializes mipmaps. The tracked helper and stage hook, not generated metadata, persist across clean checkouts.

Existing **lean A98** export tuner `tools/prepare-playable-a98-lean.py:tune()` already forces mips true on every texture (including road), VRAM compression mode 2 on non-HDR/displacement, and size limit 2048. Therefore prior APK may already differ materially from local native launch; A103 is not proof of newly enabled Android mips. For exact local/lean source quality parity on these 11 house maps, call narrow policy AFTER generic lean tune, before second import. Keep lossless mode 0 and no size conversion on these 11, matching tested source image data. Do not remove existing global road mip setting or change other lean policy.

Tracked candidate helper: `tools/stage_house_mips_a103.py`. Proposed stage hook immediately after A15 material copy:

    from stage_house_mips_a103 import tune as tune_house_mips_a103
    print("A103_HOUSE_MIP_POLICY", tune_house_mips_a103(root/"native", apply=True,
          allow_missing_imports=True))

For future lean tuner (only after generic import tuning):

    from stage_house_mips_a103 import tune as tune_house_mips_a103
    print("A103_HOUSE_MIP_POLICY_LEAN", tune_house_mips_a103(dst, apply=True))

Alternatively CI can invoke helper as CLI after the first import and again after lean tuner:

    python tools/stage_house_mips_a103.py --native native --apply
    godot --headless --path native --editor --import --quit
    python tools/stage_house_mips_a103.py --native native --verify
    godot --headless --path native --script res://test_house_mip_import_a103.gd

Native/lean actual imported pixel parity test should report A103_ACTUAL_IMPORT_PARITY_PASS 11. This checks original decoded mip0 exactly, source format/size unchanged, full actual imported mip chain identical to the reviewed Image.generate_mipmaps(normal) output. Fail closed on any mismatch; do not declare imported/runtime parity before this actual Godot check. If import uses a different normal-renormalization path, isolate and review before shipping. No Godot import run performed for this proposal.

Python fixture test verified clean metadata absent→11 deferred; then simulated lean compression/downsize settings, after policy applied 11 exact sidecars; verification and second application are idempotent, unrelated road unchanged, mismatched source hash fails before write, original source and sidecar hashes unchanged. Command: `python tools/test_stage_house_mips_a103.py`.

## Road/grass next candidate guidance

Keep existing road mip chains for stability rather than hiding the underlying road material deficiency with uncapped alias noise. A74 road sampling uses one 2m gravel texture at p×.5 and only low-frequency multiplier/rut tint; A65 real closed gravel 1.1–4.8cm instances use 13cm grid, density fades beyond 2.1m and ends at 3.8m. A103 mip removes significant subpixel noise but exposes broad painted texture beyond this near geometry. Next isolated material study: compare genuine CC0 coarse aggregate source with documented physical scale, or derive medium-scale color/normal/roughness variation from existing actual scan in physically calibrated 2–5cm frequency bands, only where source contains that structure. Blend coarse shoulder versus compacted wheel ruts in world metres; preserve physical road relief, exact lane layout, wetness, original scan provenance, and grounded existing stones. Avoid negative global mip bias, procedural white speckle, repeating dark AO or uniformly amplified saturation. If necessary redistribute existing A65 instance budget into visible 4–6m stones above pixel-size threshold rather than increasing triangles; validate same actual root contact and native cost.

Grass: A82/R2/R3/A91/A93R2 asset studies did not meet visual gate; do not add another generic grass blade variant. Existing A57 geometry and A74 leaf texture remain. Solve the visible substrate-to-canopy color/coverage mismatch via source-derived exact A57 orthographic coverage/material footprint and physically consistent substrate shading near/mid/far; not a new tuft card replacement. At human-eye and macro camera, verify root contact, filtered coverage without black speckles, coherent shade/roughness and silhouette, plus actual matched budget. Prior A101 ground optimization gave no performance gain, so profile current draw/shadow/house/foliage bottlenecks before significant additional geometry. Separate visual aesthetic from numeric filtering and avoid claiming hyperrealism until actual independently inspected native views.
