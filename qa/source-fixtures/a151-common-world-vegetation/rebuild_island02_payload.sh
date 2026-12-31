#!/usr/bin/env bash
set -euo pipefail
# Args: native staged project root, fresh separate scratch output, optional stage to copy after exact proof.
[[ $# -ge 2 && $# -le 3 ]]
script="$(cd "$(dirname "$0")" && pwd)"
native="$(realpath "$1")"
out="$(realpath -m "$2")"
[[ ! -e "$out" ]] || { echo "Fresh output required"; exit 1; }
[[ "$out" != "$native" && "$out/" != "$native/"* ]]
source="$native/assets/generated/tree-a26"
[[ -d "$source" ]]
export PYTHONHASHSEED=0 LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=llvmpipe
python "$script/family_card_bake.py" --family island_tree_02 --source-dir "$source" --out "$out" --mode bake
python "$script/family_make_explicit_mips.py" --family island_tree_02 --source-dir "$source" --out "$out"
cp "$script/save_lossless_native.gd" "$script/check-alpha-allmips.gd" "$out/import-pilot/"
cp "$script/tune-pilot-import.py" "$out/"
(
 cd "$out/import-pilot"
 godot --headless --script save_lossless_native.gd
 godot --headless --editor --import
 python ../tune-pilot-import.py
 godot --headless --editor --import
 godot --headless --script check-alpha-allmips.gd
)
args=()
if [[ "${3:-}" == "stage" ]]; then args+=(--stage-native "$native"); fi
python "$script/verify_island02_payload.py" --out "$out" "${args[@]}"
