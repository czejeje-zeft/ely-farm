#!/usr/bin/env bash
# Execute only after existing R5 exact 815/canonical-combine staging gates.
# usage: run_s19_full_headless.sh GODOT SOURCE_NATIVE DISPOSABLE_STAGE OUTPUT
set -Eeuo pipefail
godot="$1"; source="$2"; stage="$3"; out="$4"
fixture="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$out"; out="$(cd "$out" && pwd)"
test ! -e "$out/proof.json";test ! -e "$out/native.log"
trap 'rc=$?; printf "exit=%s\n" "$rc" > "$out/EXIT.txt"; exit "$rc"' EXIT
python "$fixture/stage_s19_combined.py" --source "$source" --stage "$stage" --fixture "$fixture" --receipt "$out/stage-receipt.json"
export XDG_DATA_HOME="$out/xdg-data" XDG_CONFIG_HOME="$out/xdg-config"
test ! -e "$XDG_DATA_HOME";test ! -e "$XDG_CONFIG_HOME"
export ELY_S19_FULL_OUT="$out"
timeout 180 "$godot" --headless --path "$stage" --editor --import --quit > "$out/import.log" 2>&1
if grep -E 'SCRIPT ERROR|Parse Error|ERROR:|Leaked instance|ObjectDB' "$out/import.log"; then exit 1; fi
python "$fixture/watch_s19.py" "$godot" --headless --path "$stage" --audio-driver Dummy res://qa_fish_full_estate_s19.tscn -- --a130-fish-s19-full-headless
grep -Fq 'S19_ACTUAL_FULL_ESTATE_FISH_NEW_SAVE_CONTINUE_PASS' "$out/native.log"
if grep -E 'SCRIPT ERROR|Parse Error|ERROR:|WARNING:|Leaked instance|ObjectDB' "$out/native.log"; then exit 1; fi
python - "$out" <<'PY'
import json,pathlib,sys
p=pathlib.Path(sys.argv[1]);r=json.loads((p/"proof.json").read_text())
assert r["actual_full_estate"] and r["headless"] and r["actual_menu_new_save_continue"]
assert r["actual_source_station_rays"]==12 and r["source_fish"]==60 and r["source_facade45_preserved"]
assert r["same_canonical_ledger_clock"] and r["save_schema5"] and r["model_reconstructed"]
assert not r["native_visual_claimed"] and not r["physical_android_claimed"] and not r["fish_harvest_enabled"] and not r["biological_accuracy_claimed"]
assert len(r["actual_shop_receipts"])==2
assert r["closed"]["closed_calendar_days"]==r["pending"]["closed_calendar_days"]+1
assert r["continued"]["closed_calendar_days"]==r["closed"]["closed_calendar_days"]
assert r["continued"]["cells"]["sepat"]["pending_today_offered_mg"]==24000
print("S19_ACTUAL_FULL_ESTATE_PROOF_VERIFIED")
PY
