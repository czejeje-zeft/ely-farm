#!/usr/bin/env bash
# Exact R5 canonical 815 stage already ready. One site/scenario only.
set -Eeuo pipefail
godot="$1";source="$2";stage="$3";out="$4";site="$5";scenario="$6"
fixture="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$out";out="$(cd "$out" && pwd)"
test ! -e "$out/proof.json";test ! -e "$out/stage-receipt.json"
trap 'rc=$?; printf "exit=%s\n" "$rc" > "$out/EXIT.txt"; exit "$rc"' EXIT
python "$fixture/stage_a145_water_qa.py" --source "$source" --stage "$stage" --fixture "$fixture" --output "$out/stage-receipt.json"
export XDG_DATA_HOME="$out/xdg-data" XDG_CONFIG_HOME="$out/xdg-config"
test ! -e "$XDG_DATA_HOME";test ! -e "$XDG_CONFIG_HOME"
timeout 180 "$godot" --headless --path "$stage" --editor --import --quit > "$out/import.log" 2>&1
if grep -E 'SCRIPT ERROR|Parse Error|ERROR:|Leaked instance|ObjectDB' "$out/import.log"; then exit 1; fi
test ! -e "$stage/qa_parse_guard.gd"
cp qa/source-fixtures/a136-visual-parse-gate/qa_parse_guard.gd "$stage/"
timeout 45 "$godot" --headless --path "$stage" --script res://qa_parse_guard.gd -- res://estate_a145_water_sky_qa.gd > "$out/parse.log" 2>&1
rm -f "$stage/qa_parse_guard.gd" "$stage/qa_parse_guard.gd.uid"
grep -Fq 'A136_VISUAL_QA_ACTUAL_SOURCE_PARSE_PASS res://estate_a145_water_sky_qa.gd' "$out/parse.log"
if grep -E 'SCRIPT ERROR|Parse Error|ERROR:|Leaked instance|ObjectDB' "$out/parse.log"; then exit 1; fi
export ELY_A145_WATER_OUT="$out" ELY_A145_WATER_SITE="$site" ELY_A145_WATER_SCENARIO="$scenario"
LIBGL_ALWAYS_SOFTWARE=1 python "$fixture/watch_water_native.py" xvfb-run -a -s '-screen 0 1280x720x24' "$godot" --path "$stage" --rendering-method gl_compatibility --audio-driver Dummy --resolution 1280x720 res://estate_a145_water_sky_qa.tscn
grep -Fq "A145_ACTUAL_WATER_SKY_AB_CAPTURED_REVIEW_REQUIRED $site $scenario" "$out/native.log"
if grep -E 'SCRIPT ERROR|Parse Error|ERROR:|Leaked instance|ObjectDB' "$out/native.log"; then exit 1; fi
python "$fixture/measure_native_water_roi.py" "$out"
