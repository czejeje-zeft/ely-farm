#!/usr/bin/env bash
# Once, after unchanged R5 full materialization/lean 815/canonical import.
# No duplicate raw source import, no GPU render, no export or source push.
set -Eeuo pipefail
godot="$1";source="$2";stage="$3";out="$4"
fixture="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$out";out="$(cd "$out" && pwd)"
test ! -e "$out/combined-proof.json";test ! -e "$out/canonical-metadata"
trap 'rc=$?; printf "exit=%s\n" "$rc" > "$out/EXIT.txt"; exit "$rc"' EXIT
mkdir "$out/canonical-metadata" "$out/s19-review-metadata"
meta=(project.godot export_presets.cfg a136-runtime-manifest.json)
for n in "${meta[@]}"; do cp "$stage/$n" "$out/canonical-metadata/$n"; done
# First actual candidate (fish only) must pass before S24 overlay can start.
bash "$fixture/../a130-fish-s19-review/run_s19_review_headless.sh" "$godot" "$source" "$stage" "$out/s19-only" | tee "$out/s19-only-review.log"
grep -Fq 'S19_EXPLICIT_REVIEW_STARTUP_ACTUAL_HEADLESS_PASS' "$out/s19-only-review.log"
for n in "${meta[@]}"; do
 cp "$stage/$n" "$out/s19-review-metadata/$n"
 cp "$out/canonical-metadata/$n" "$stage/$n"
 cmp "$out/canonical-metadata/$n" "$stage/$n"
done
# S19's exact source overlay stays present; only the three metadata files
# restore their original canonical R5 state for S24 preimage checks.
python "$fixture/stage_s24_canonical.py" --source "$source" --stage "$stage" --fixture "$fixture/../a130-livestock-s24" --receipt "$out/s24-stage-receipt.json"
python "$fixture/merge_s19_s24_review_stage.py" --source "$source" --stage "$stage" --out "$out"
# One script-only re-import; canonical asset files/resources remain intact.
export XDG_DATA_HOME="$out/combined-import-data" XDG_CONFIG_HOME="$out/combined-import-config"
timeout 180 "$godot" --headless --path "$stage" --editor --import --quit > "$out/combined-import.log" 2>&1
if grep -E 'SCRIPT ERROR|Parse Error|ERROR:|Leaked instance|ObjectDB' "$out/combined-import.log"; then exit 1; fi
timeout 180 "$godot" --headless --path "$stage" --script res://lean_check_a136.gd --quit-after 8000 > "$out/combined-lean-resources.log" 2>&1
grep -Fq 'A136_LEAN_RESOURCES_OK 815' "$out/combined-lean-resources.log"
grep -Fq 'A136_RUNTIME_ROOT_SCRIPT_VALID estate_integrated_a130_fish_s18_candidate.tscn' "$out/combined-lean-resources.log"
if grep -E 'SCRIPT ERROR|Parse Error|ERROR:|WARNING:|Leaked instance|ObjectDB' "$out/combined-lean-resources.log"; then exit 1; fi
# Run both on the SAME combined stage/product menu and world, with separate
# fresh XDG homes so neither QA writes into the other's test save.
mkdir "$out/combined-s19" "$out/combined-s24"
export ELY_S19_FULL_OUT="$out/combined-s19"
export XDG_DATA_HOME="$out/combined-s19/xdg-data" XDG_CONFIG_HOME="$out/combined-s19/xdg-config"
test ! -e "$XDG_DATA_HOME";test ! -e "$XDG_CONFIG_HOME"
python "$fixture/../a130-fish-s19/watch_s19.py" "$godot" --headless --path "$stage" --audio-driver Dummy res://qa_fish_full_estate_s19.tscn -- --a130-fish-s19-full-headless
export ELY_S24_COMBINED_OUT="$out/combined-s24"
export XDG_DATA_HOME="$out/combined-s24/xdg-data" XDG_CONFIG_HOME="$out/combined-s24/xdg-config"
test ! -e "$XDG_DATA_HOME";test ! -e "$XDG_CONFIG_HOME"
python "$fixture/watch_s24_combined.py" "$godot" --headless --path "$stage" --audio-driver Dummy res://qa_livestock_prearrival_s24_combined.tscn -- --a130-livestock-s24-combined-product-headless
python "$fixture/verify_combined_proofs.py" "$out"
