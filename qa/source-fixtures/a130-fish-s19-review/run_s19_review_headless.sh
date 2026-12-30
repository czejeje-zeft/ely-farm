#!/usr/bin/env bash
set -Eeuo pipefail
# After unchanged R5 exact 815 canonical stage materialization. No templates/export.
godot="$1";source="$2";stage="$3";out="$4"
fixture="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$out";out="$(cd "$out" && pwd)"
test ! -e "$out/proof.json";test ! -e "$out/native.log"
trap 'rc=$?; printf "exit=%s\n" "$rc" > "$out/EXIT.txt"; exit "$rc"' EXIT
python "$fixture/stage_s19_review_candidate.py" --source "$source" --stage "$stage" --output "$out"
export XDG_DATA_HOME="$out/xdg-data" XDG_CONFIG_HOME="$out/xdg-config"
test ! -e "$XDG_DATA_HOME";test ! -e "$XDG_CONFIG_HOME"
export ELY_S19_FULL_OUT="$out"
timeout 180 "$godot" --headless --path "$stage" --editor --import --quit > "$out/import.log" 2>&1
if grep -E 'SCRIPT ERROR|Parse Error|ERROR:|Leaked instance|ObjectDB' "$out/import.log"; then exit 1; fi
timeout 180 "$godot" --headless --path "$stage" --script res://lean_check_a136.gd --quit-after 8000 > "$out/lean-resources.log" 2>&1
grep -Fq 'A136_LEAN_RESOURCES_OK 815' "$out/lean-resources.log"
grep -Fq 'A136_RUNTIME_ROOT_SCRIPT_VALID estate_integrated_a130_fish_s18_candidate.tscn' "$out/lean-resources.log"
if grep -E 'SCRIPT ERROR|Parse Error|ERROR:|WARNING:|Leaked instance|ObjectDB' "$out/lean-resources.log"; then exit 1; fi
python "$fixture/../a130-fish-s19/watch_s19.py" "$godot" --headless --path "$stage" --audio-driver Dummy res://qa_fish_full_estate_s19.tscn -- --a130-fish-s19-full-headless
grep -Fq 'S19_ACTUAL_FULL_ESTATE_FISH_NEW_SAVE_CONTINUE_PASS' "$out/native.log"
if grep -E 'SCRIPT ERROR|Parse Error|ERROR:|WARNING:|Leaked instance|ObjectDB' "$out/native.log"; then exit 1; fi
python - "$out" <<'PY'
import json,pathlib,sys
p=pathlib.Path(sys.argv[1]);r=json.loads((p/"proof.json").read_text());s=json.loads((p/"review-stage-receipt.json").read_text())
assert s["candidate_stage_only"] and s["asset_count"]==815 and s["candidate_default_startup"]=="menu_integrated_a130_fish_s18_candidate.tscn"
assert s["candidate_world"]=="estate_integrated_a130_fish_s18_candidate.tscn" and s["canonical_assets_preserved"] and s["canonical_data_preserved"]
assert r["actual_full_estate"] and r["headless"] and r["actual_menu_new_save_continue"] and r["same_canonical_ledger_clock"] and r["save_schema5"] and r["model_reconstructed"]
assert r["actual_source_station_rays"]==12 and r["source_fish"]==60 and r["source_facade45_preserved"] and len(r["actual_shop_receipts"])==2
assert not any(r[k] for k in ("native_visual_claimed","physical_android_claimed","fish_harvest_enabled","biological_accuracy_claimed"))
assert r["continued"]["closed_calendar_days"]==r["closed"]["closed_calendar_days"] and r["continued"]["cells"]["sepat"]["pending_today_offered_mg"]==24000
print("S19_EXPLICIT_REVIEW_STARTUP_ACTUAL_HEADLESS_PASS")
PY
