"""Change only a staged export copy; never modify baseline native project."""
from pathlib import Path
import argparse, re

parser = argparse.ArgumentParser()
parser.add_argument("project", type=Path)
args = parser.parse_args()
root = args.project.resolve()
assert root.name == "a27-native", "Pass an isolated staged a27-native directory"
project = root / "project.godot"
text = project.read_text(encoding="utf-8")
assert 'run/main_scene="res://menu.tscn"' in text
text = text.replace('run/main_scene="res://menu.tscn"', 'run/main_scene="res://play_a27.tscn"')
text = re.sub(r'(?m)^config/name=.*$', 'config/name="Ely Farm Courtyard A27 (Test)"', text)
project.write_text(text, encoding="utf-8")
# All dynamic ResourceLoader dependencies of A27 plus the inherited A15/A23-A26 scene.
retain_assets = {"audio-candidate", "door-lab", "human-candidates", "plant-a12", "tools-a13", "sfx-a14", "house-a15", "tree-candidates", "lighting", "house-materials", "pasture-a22", "courtyard-a23", "grass-a24", "tree-a25", "tree-a26"}
retain_scripts = {"house_a15_builder.*", "house_a15_tile.*", "courtyard_a23*", "house_a23*", "masonry_a23*", "grass_a24*", "tree_a25*", "tree_a26*", "courtyard_a26*", "play_a27.*", "courtyard_climate_a27.*"}
presets = root / "export_presets.cfg"
s = presets.read_text(encoding="utf-8")
def filter_excludes(m):
    keep = []
    for pattern in m.group(1).split(","):
        parts = pattern.split("/")
        if len(parts) >= 4 and parts[:2] == ["assets", "generated"] and parts[2] in retain_assets:
            continue
        if pattern in retain_scripts:
            continue
        keep.append(pattern)
    keep.extend(["test_*", "tree_a25_sustained_lab.*", "tree_a26_root_lab.*"])
    return 'exclude_filter="' + ",".join(dict.fromkeys(keep)) + '"'
s = re.sub(r'^exclude_filter="([^"\n]*)"$', filter_excludes, s, flags=re.M)
s = s.replace('package/unique_name="com.elyfarm.game"', 'package/unique_name="id.elyfarm.courtyard.a27"').replace('package/name="Ely Farm"', 'package/name="Ely Farm Courtyard A27"').replace('version/code=3', 'version/code=27').replace('version/name="0.3.0"', 'version/name="0.27.0-test"')
presets.write_text(s, encoding="utf-8")
for path in ["play_a27.tscn", "play_a27.gd", "courtyard_climate_a27.gd", "assets/generated/human-candidates/farmer-adult-asian-animated.glb", "assets/generated/audio-candidate/forest-rain-loop.ogg", "assets/generated/tree-a26/manifest.json", "assets/generated/house-a15/house-plan.json", "assets/generated/grass-a24/manifest.json", "assets/generated/courtyard-a23/courtyard-sky.hdr"]:
    assert (root / path).is_file(), f"Missing candidate dependency: {path}"
print("A27_EXPORT_COPY_READY", root)
