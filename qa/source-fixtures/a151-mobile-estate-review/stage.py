"""Prepare only the ephemeral Mobile native QA wrapper and exact validated sky display suffix.
No original source repository files, default project, asset imports or quality settings modified."""
import argparse,hashlib,json,shutil
from pathlib import Path
ROOT=Path(__file__).resolve().parent
RAW_SKY="3e31234660d948271526e01f79a9eec137bf0d7d14b8ec8907728e6f29e99e1f"
ACTIVE_SKY="771c6c27e8ffa1ad23941ab65e3ee38adfe1e62a923925490ae89f6b59561481"
INCLUDE="e9ea9f3a9297c7a0f606a54b7c58bf0b82c1e0cae0c1062e5c60a9467e63f9f6"
TERRAIN="f3e6a25fb6fc76feb56a4e90b8e0e988cd7de5cfa8cad52c5b054bf8be6e587d"
SOURCE_SUFFIX="COLOR=mix(night,day,daylight)+sunset+sun_component;"
ADAPTER_SUFFIX="vec3 source_color_legacy=mix(night,day,daylight)+sunset+sun_component;\n    COLOR=source_color_legacy;\n    if(!AT_CUBEMAP_PASS&&!AT_HALF_RES_PASS&&!AT_QUARTER_RES_PASS) COLOR=legacy_display_rd(source_color_legacy);"
def sha(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def main(repo,stage,out,phase):
 repo=repo.resolve();stage=stage.resolve();assert stage.name=="a136-native" and not stage.is_relative_to(repo)
 project=stage/"project.godot";canonical=json.loads((stage/"a136-runtime-manifest.json").read_text())
 assert len(canonical["assets"])==815 and canonical["startup"]=="menu_integrated_a124_farm_life_review.tscn"
 assert 'run/main_scene="res://menu_integrated_a124_farm_life_review.tscn"' in project.read_text() and "Terrain3D" not in project.read_text()
 assert not (stage/"addons/terrain_3d").exists() and not any(stage.rglob("*.gdextension"))
 source=repo/"native/climate_sky_a121r2_photo_candidate.gdshader";target=stage/source.name
 assert sha(source)==RAW_SKY and sha(ROOT/"native/sky_rd_analytic.gdshaderinc")==INCLUDE
 ref=repo/"qa/source-fixtures/a151-terrain-runtime/prior-day-source.json"
 assert sha(ref)==TERRAIN
 sky=json.loads((ROOT/"mobile-sky-accepted.json").read_text())
 assert sky["source_shader_sha256"]==RAW_SKY and sky["active_shader_sha256"]==ACTIVE_SKY
 for r in sky["source_texture_receipts"].values():
  f=stage/r["path"].removeprefix("res://");assert sha(f)==r["raw_source_sha256"],f
 copies={"a136_default_farmlife_qa.gd":repo/"native/a136_default_farmlife_qa.gd",
  "a150_grass_runtime_qa.gd":ROOT/"native/mobile_estate_route_qa.gd",
  "night_owner_gate.gd":ROOT/"native/night_owner_gate.gd",
  "wet_history_replay_a151r4.gd":ROOT/"native/wet_history_replay_a151r4.gd",
  "sky_rd_analytic.gdshaderinc":ROOT/"native/sky_rd_analytic.gdshaderinc",
  "mobile-terrain-source.json":ref,"mobile-sky-accepted.json":ROOT/"mobile-sky-accepted.json",
  "vegetation-gl-reference.json":ROOT/"vegetation-gl-reference.json"}
 if phase=="stage":
  assert sha(target)==RAW_SKY
  project_before=sha(project)
  raw=source.read_text()
  assert raw.count("shader_type sky;")==raw.count(SOURCE_SUFFIX)==1
  candidate=raw.replace("shader_type sky;",'shader_type sky;\n#include "res://sky_rd_analytic.gdshaderinc"').replace(SOURCE_SUFFIX,ADAPTER_SUFFIX)
  assert hashlib.sha256(candidate.encode()).hexdigest()==ACTIVE_SKY
  for n,p in copies.items():
   t=stage/n
   if t.exists():
    # Existing base QA path may be staged already; allow only its original
    # exact source, never overwrite a different prior experiment.
    if n=="a150_grass_runtime_qa.gd":assert sha(t)==sha(repo/"native"/n)
    else:assert sha(t)==sha(p),n
   shutil.copy2(p,t)
  target.write_text(candidate)
  assert sha(project)==project_before
  receipt={"stage_project_sha256":project_before,"source_sha256":sha(source),"adapted_staged_sha256":sha(target),"copies":{n:sha(stage/n) for n in copies},"canonical_asset_count":815,"source_repo_unchanged":True,"only_ephemeral_shader_changed":True,"original_menu_default_and_actual_climate_binding_unchanged":True,"terrain3d_not_materialized":True}
  out.write_text(json.dumps(receipt,indent=2)+"\n")
 else:
  receipt=json.loads(out.read_text())
  assert receipt["stage_project_sha256"]==sha(project)
  assert receipt["copies"]=={n:sha(stage/n) for n in copies}
 assert sha(source)==RAW_SKY and sha(target)==ACTIVE_SKY and sha(stage/"sky_rd_analytic.gdshaderinc")==INCLUDE
 assert sha(stage/"mobile-terrain-source.json")==TERRAIN
 print("A151_MOBILE_ESTATE_EXACT_STAGE",phase)
if __name__=="__main__":
 p=argparse.ArgumentParser();p.add_argument("--repo",type=Path,required=True);p.add_argument("--stage",type=Path,required=True);p.add_argument("--out",type=Path,required=True);p.add_argument("--phase",choices=("stage","verify"),required=True);a=p.parse_args();main(a.repo,a.stage,a.out,a.phase)
