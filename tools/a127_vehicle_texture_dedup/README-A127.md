# A127 staged-only vehicle texture deduplication — verified

The source assets remain unchanged. The derivative transforms only 18 exact
GLBs in a fresh isolated lean export stage, before the first Godot import.
330 original embedded/extracted image uses are mapped to 48 canonical external
textures. Keys include encoded-image SHA-256, material-role set, and original
texture import-parameter SHA-256; URI names cannot alias color and normal
roles. Exact GLB candidate hashes and 3,452 nonimage bufferView payload hashes
are recorded. The copied runtime manifest changes from 348 vehicle resource
paths to 66 (18+48). The original manifest and source are never edited.

## Verified results
- Actual Godot 4.8 baseline and candidate imported all 18 real GLBs, comparing
  966 material texture slots and all captured geometry, packed mesh/LOD data,
  node/model transforms, animation/skin and stored material properties.
- Actual simultaneous runtime Texture2D identities 330 → 48.
- Under the actual production generic lean policy (VRAM mode 2, mipmaps true,
  size limit 2048, high quality false, detect_3d off; import ETC2/ASTC enabled),
  all 330 mapped S3TC streams and 330 ETC2 streams are byte-identical to the
  canonical streams. Actual Godot CPU decompression confirms decoded pixel
  and mip identity for all 96 unique platform representatives.
- Both desktop and Android vehicle-only exports are actual Godot PCK packs:
  59,851,328 → 34,109,348 B (saving 25,741,980 B, 43.01% of the isolated
  vehicle pack). Desktop PCK ran from empty directories. Android export
  contains ETC2 only, but physical Android execution remains untested. Whole
  estate APK/ZIP savings must be measured in whole-project CI.
- The isolated apply-stage test verified all 348 original source hashes
  after the change, exact deterministic transformed GLB outputs, and no old
  direct texture name reference in included source scripts. Production hook
  must repeat the direct-reference scan on the full copied stage.

## Integration
Keep dedup.py, apply_staged.py, expected-vehicle-derivative.json, and
initial-texture-params.txt together (e.g. tools/a127_vehicle_texture_dedup/).
Call after fresh lean source copy (prepare-playable-a106-lean.py or successor)
and before any Godot --import:

    python tools/a127_vehicle_texture_dedup/apply_staged.py \
      --source native \
      --stage /path/to/aNNN-native-fresh-stage \
      --expected tools/a127_vehicle_texture_dedup/expected-vehicle-derivative.json \
      --params tools/a127_vehicle_texture_dedup/initial-texture-params.txt \
      --receipt /path/outside-source-and-stage/a127-stage-proof.json

The stage must have exactly one aNNN-runtime-manifest.json, a matching
aNNN-native* folder name, and no .godot directory. All source and staged
GLB/image hashes must match the verified allowlist, direct references must be
absent, and all nonstandard import policies are rejected. The transformer
checks every deterministic output SHA before replacing/removing only copied
stage files. On any failure discard the fresh isolated stage and preserve the
original source. The generic lean texture tune then runs normally on the
new canonical texture .import files. No geometry scaling, quality reduction,
LOD removal, or source attribution changes are made.

final-proof.json summarizes actual runtime/export/decode evidence. The
full actual runtime JSON files are large; verify_actual.py preserves
per-model normalized hashes and canonical texture proof without duplicating
the raw PCKs or GLB assets. staged/manifest.json is the source geometry
binary receipt. decode/decoded-proof.json is actual Godot decoded evidence.
