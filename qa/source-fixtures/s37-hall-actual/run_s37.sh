#!/usr/bin/env bash
# Source package command only. No checkout/build/export/CI dispatch.
set -Eeuo pipefail
if [[ $# != 4 ]]; then echo "usage: run_s37.sh <source/native> <canonical-stage> <new-output-dir> <gl_compatibility|mobile>" >&2; exit 2; fi
source=$(realpath "$1"); stage=$(realpath "$2"); out=$(realpath -m "$3"); renderer=$4
[[ $renderer = gl_compatibility || $renderer = mobile ]]
root=$(cd "$(dirname "$0")" && pwd)
godot=${GODOT_48_BIN:-godot}
"$godot" --version | grep -F '4.8.stable.official.6b1d9928d'
test ! -e "$out/proof.json"
python "$root/stage_s37.py" "$source" "$stage" "$out"
export ELY_S37_OUT="$out" ELY_S37_RENDERER="$renderer"
export XDG_DATA_HOME="$out/clean-native-data" XDG_CONFIG_HOME="$out/clean-native-config"
test ! -e "$XDG_DATA_HOME"; test ! -e "$XDG_CONFIG_HOME"
timeout 180 "$godot" --headless --path "$stage" --editor --import --quit >"$out/import.log" 2>&1
if grep -E 'SCRIPT ERROR|Parse Error|ERROR:|Leaked instance|ObjectDB' "$out/import.log"; then exit 1; fi
timeout 45 "$godot" --headless --path "$stage" --script res://qa_parse_guard_s37.gd -- res://qa_hall_s37.gd >"$out/parse.log" 2>&1
grep -F 'S37_ACTUAL_SOURCE_PARSE_PASS res://qa_hall_s37.gd' "$out/parse.log"
if grep -E 'SCRIPT ERROR|Parse Error|ERROR:|Leaked instance|ObjectDB' "$out/parse.log"; then exit 1; fi
args=(--s37-hall-source-review)
if [[ ${ELY_S37_CONDITIONAL_DAY_DUSK:-0} = 1 ]]; then args+=(--s37-conditional-day-dusk); fi
# Parent must select renderer. Do not fall back/switch automatically.
python "$root/native_watchdog_s37.py" --out "$out" --total 1800 --setup 420 --shot 240 --cleanup 45 -- xvfb-run -a -s '-screen 0 1280x720x24' "$godot" --path "$stage" --rendering-method "$renderer" --audio-driver Dummy --resolution 1280x720 res://qa_hall_s37.tscn -- "${args[@]}"
if grep -E 'SCRIPT ERROR|Parse Error|SHADER ERROR|Shader compilation failed|ERROR:|Leaked instance|ObjectDB' "$out/native.log"; then exit 1; fi
grep -F 'S37_ACTUAL_NATIVE_HALL_QA_COMPLETE ' "$out/native.log"
python "$root/verify_actual_s37.py" "$stage" "$out" | tee "$out/verify.log"
