#!/usr/bin/env bash
# One canonical stage; one overlay and import; two isolated native processes.
set -Eeuo pipefail
godot="$1";source="$2";stage="$3";out="$4"
fixture="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$out";out="$(cd "$out" && pwd)"
test ! -e "$out/stage-receipt.json"
test ! -e "$out/river-daylight";test ! -e "$out/river-night"
trap 'rc=$?; printf "exit=%s\n" "$rc" > "$out/EXIT.txt"; exit "$rc"' EXIT
python "$fixture/stage_a145_water_qa.py" --source "$source" --stage "$stage" --fixture "$fixture" --output "$out/stage-receipt.json"
timeout 180 "$godot" --headless --path "$stage" --editor --import --quit > "$out/import.log" 2>&1
if grep -E 'SCRIPT ERROR|Parse Error|ERROR:|Leaked instance|ObjectDB' "$out/import.log"; then exit 1; fi
test ! -e "$stage/qa_parse_guard.gd"
cp qa/source-fixtures/a136-visual-parse-gate/qa_parse_guard.gd "$stage/"
for script in a145_water_sky_binding.gd estate_a145_water_sky_qa.gd; do
 timeout 45 "$godot" --headless --path "$stage" --script res://qa_parse_guard.gd -- "res://$script" > "$out/$script.parse.log" 2>&1
 grep -Fq "A136_VISUAL_QA_ACTUAL_SOURCE_PARSE_PASS res://$script" "$out/$script.parse.log"
 if grep -E 'SCRIPT ERROR|Parse Error|ERROR:|Leaked instance|ObjectDB' "$out/$script.parse.log"; then exit 1; fi
done
rm -f "$stage/qa_parse_guard.gd" "$stage/qa_parse_guard.gd.uid"
timeout 480 "$godot" --headless --verbose --path "$stage" --script res://lean_check_a136.gd --quit-after 8000 > "$out/lean-after-overlay.log" 2>&1
grep -Fq 'A136_LEAN_RESOURCES_OK 815' "$out/lean-after-overlay.log"
if grep -E 'SCRIPT ERROR|Parse Error|ERROR:|WARNING:|Leaked instance|ObjectDB' "$out/lean-after-overlay.log"; then exit 1; fi
for scenario in daylight night; do
  run="$out/river-$scenario";mkdir "$run"
  export XDG_DATA_HOME="$RUNNER_TEMP/w146-$scenario-xdg-data" XDG_CONFIG_HOME="$RUNNER_TEMP/w146-$scenario-xdg-config"
  test ! -e "$XDG_DATA_HOME";test ! -e "$XDG_CONFIG_HOME"
  export ELY_A145_WATER_OUT="$run" ELY_A145_WATER_SITE=river ELY_A145_WATER_SCENARIO="$scenario"
  LIBGL_ALWAYS_SOFTWARE=1 python "$fixture/watch_water_native.py" xvfb-run -a -s '-screen 0 1280x720x24' "$godot" --path "$stage" --rendering-method gl_compatibility --audio-driver Dummy --resolution 1280x720 res://estate_a145_water_sky_qa.tscn
  grep -Fq "W146_ACTUAL_RIVER_ONLY_AB_CAPTURED_REVIEW_REQUIRED river $scenario" "$run/native.log"
  if grep -E 'SCRIPT ERROR|Parse Error|SHADER ERROR|Shader compilation failed|ERROR:|Leaked instance|ObjectDB' "$run/native.log"; then exit 1; fi
  python "$fixture/measure_native_water_roi.py" "$run"
  unset XDG_DATA_HOME XDG_CONFIG_HOME
done
python "$fixture/verify_w145_day_night.py" "$out"
