#!/usr/bin/env bash
# Run after canonical R5 815-asset staging AND optional S19 staging first.
# usage: run_s24_full_headless.sh GODOT SOURCE_NATIVE DISPOSABLE_STAGE OUTPUT
set -Eeuo pipefail
godot="$1"; source="$2"; stage="$3"; out="$4"
fixture="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$out"; out="$(cd "$out" && pwd)"
test ! -e "$out/proof.json";test ! -e "$out/native.log"
trap 'rc=$?; printf "exit=%s\n" "$rc" > "$out/EXIT.txt"; exit "$rc"' EXIT
python "$fixture/stage_s24.py" --source "$source" --stage "$stage" --fixture "$fixture" --receipt "$out/stage-receipt.json"
export XDG_DATA_HOME="$out/xdg-data" XDG_CONFIG_HOME="$out/xdg-config"
test ! -e "$XDG_DATA_HOME";test ! -e "$XDG_CONFIG_HOME"
export ELY_S24_FULL_OUT="$out"
timeout 180 "$godot" --headless --path "$stage" --editor --import --quit > "$out/import.log" 2>&1
if grep -E 'SCRIPT ERROR|Parse Error|ERROR:|Leaked instance|ObjectDB' "$out/import.log"; then exit 1; fi
python "$fixture/watch_s24.py" "$godot" --headless --path "$stage" --audio-driver Dummy res://qa_livestock_prearrival_s24.tscn -- --a130-livestock-s24-full-headless
grep -Fq 'S24_ACTUAL_FULL_ESTATE_PREARRIVAL_NEW_SAVE_CONTINUE_PASS' "$out/native.log"
if grep -E 'SCRIPT ERROR|Parse Error|ERROR:|WARNING:|Leaked instance|ObjectDB' "$out/native.log"; then exit 1; fi
python - "$out" <<'PY'
import json,pathlib,sys
p=pathlib.Path(sys.argv[1]);r=json.loads((p/'proof.json').read_text())
for k in ('actual_full_estate','headless','actual_menu_new_save_continue','prearrival_no_output','zero_ledger_transitions','actual_shop_empty_holding','save_schema5'):assert r[k]
for k in ('year2_arrival_released','native_visual_claimed','physical_android_claimed'):assert not r[k]
assert r['native_nest_E_denials']==8 and r['source_before']==r['source_after']
a=r['source_before'];assert a['roster']==206 and a['year1_inactive'] and a['facade_a55_preserved']
assert set(a['anchors'])=={'hen','duck','goose','turkey'}
assert all(v['source_box_count']==3 and v['guard_closed'] for v in a['anchors'].values())
print('S24_ACTUAL_FULL_ESTATE_PROOF_VERIFIED')
PY
