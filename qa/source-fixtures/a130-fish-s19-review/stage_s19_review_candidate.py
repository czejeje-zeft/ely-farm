"""Build an explicitly named fish review only from the *canonical finalized R5 stage*.
Original R5 tree, source catalog, manifest and default startup never written.
Review recipe is NOT input directly to prepare-playable-a106-lean.py."""
import argparse,hashlib,json,pathlib,re,subprocess,sys
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def replace_once(s,a,b):
 assert s.count(a)==1,a
 return s.replace(a,b)
def run(source,stage,output):
 this=pathlib.Path(__file__).resolve().parent
 source,stage,output=map(lambda x:pathlib.Path(x).resolve(),(source,stage,output))
 repo=source.parent;combined=this.parent/"a130-fish-s19"
 output.mkdir(parents=True,exist_ok=True)
 assert source.name=="native" and stage.name.startswith("a136-native") and source!=stage and source not in stage.parents
 assert output!=source and source not in output.parents and stage not in output.parents
 expected=json.loads((this/"prerequisite-preimages.json").read_text())
 for rel,row in expected.items():
  p=repo/rel
  assert p.is_file() and sha(p)==row["sha256"] and p.stat().st_size==row["bytes"],"exact prerequisite "+rel
  assert subprocess.check_output(["git","hash-object",str(p)],text=True).strip()==row["git_blob"],"exact blob "+rel
 raw=json.loads((repo/"tools/a136-lean-resource-manifest.json").read_text())
 recipe_path=repo/"tools/a136-fish-s19-review-lean-resource-manifest.json"
 recipe=json.loads(recipe_path.read_text())
 assert recipe["assets"]==raw["assets"] and recipe["data"]==raw["data"] and recipe["shaders"]==raw["shaders"]
 assert recipe["startup"]=="menu_integrated_a130_fish_s18_candidate.tscn" and recipe["runtime_world"]=="estate_integrated_a130_fish_s18_candidate.tscn"
 assert recipe["build_identity"]["package_id"]=="id.elyfarm.estate.a136.fishs19review"
 current_path=stage/"a136-runtime-manifest.json";current=json.loads(current_path.read_text())
 assert len(current["assets"])==815 and current["startup"]==raw["startup"] and current["runtime_world"]==raw["runtime_world"]
 assert current["scripts"]==raw["scripts"] and current["scenes"]==raw["scenes"] and current["shaders"]==raw["shaders"]
 assert current["qa_scripts"]==raw["qa_scripts"] and current["qa_scenes"]==raw["qa_scenes"]
 assert set(current["data"])==set(raw["data"])|{"assets/farm-import-attestation/combine-exact-a136.json","assets/farm-import-attestation/combine-exact-a136-platforms.json"}
 assert current["a136r3_exact_combine_bake"]["original_source_preserved"] and current["a136r3_exact_combine_bake"]["stage_raw_removed"]
 # Byte-exact accepted S18/S19 source staging (2 overrides only inside stage).
 subprocess.run([sys.executable,str(combined/"stage_s19_combined.py"),"--source",str(source),"--stage",str(stage),"--fixture",str(combined),"--receipt",str(output/"s19-stage-receipt.json")],check=True)
 runtime=recipe.copy()
 # Preserve the stage's exact canonical derivative resource census and
 # bake receipts rather than reintroduce the 1119 raw assets.
 runtime["assets"]=current["assets"];runtime["data"]=current["data"];runtime["a136r3_exact_combine_bake"]=current["a136r3_exact_combine_bake"]
 for k in ("scripts","scenes","qa_scripts","qa_scenes"):
  assert len(runtime[k])==len(set(runtime[k])) and set(current[k]).issubset(set(runtime[k]))
  for rel in set(runtime[k])-set(current[k]):assert (stage/rel).is_file(),rel
 assert len(runtime["assets"])==815 and runtime["assets"]==current["assets"]
 # Change candidate's staged startup and app identity, never repo defaults.
 p=stage/"project.godot";v=p.read_text()
 v=replace_once(v,'run/main_scene="res://menu_integrated_a124_farm_life_review.tscn"','run/main_scene="res://'+runtime["startup"]+'"')
 v=replace_once(v,'config/name="'+raw["build_identity"]["application_name"]+' (Test)"','config/name="'+runtime["build_identity"]["application_name"]+' (Test)"')
 p.write_text(v)
 e=stage/"export_presets.cfg";cfg=e.read_text()
 old=raw["build_identity"];new=runtime["build_identity"]
 for a,b in [
  ('package/unique_name="'+old["package_id"]+'"','package/unique_name="'+new["package_id"]+'"'),
  ('package/name="'+old["application_name"]+'"','package/name="'+new["application_name"]+'"'),
  ('version/code='+str(old["version_code"]),'version/code='+str(new["version_code"])),
  ('version/name="'+old["version_name"]+'"','version/name="'+new["version_name"]+'"'),
  ('export_path="../native-build/ElyFarm-AssetLab.exe"','export_path="../native-build/ElyFarm-A136-FishS19-Review.exe"'),
  ('export_path="../native-build/ElyFarm-AssetLab.apk"','export_path="../native-build/ElyFarm-A136-FishS19-Review.apk"')]:
  cfg=replace_once(cfg,a,b)
 excluded=['lean_check_a136.gd','a136-runtime-manifest.json']+runtime["qa_scripts"]+runtime["qa_scenes"]
 cfg,n=re.subn(r'(?m)^exclude_filter=.*$', 'exclude_filter="'+','.join(excluded)+'"',cfg)
 assert n==2 and cfg.count('include_filter="*.json,*.bin,*.le18,*.txt"')==2
 e.write_text(cfg)
 current_path.write_text(json.dumps(runtime))
 # One exact QA-only assertion changes from earlier opt-in original-default
 # stage to this candidate default. Runtime/world/menu code bytes unchanged.
 q=stage/"qa_fish_full_estate_s19.gd"
 accepted=combined/"native/qa_fish_full_estate_s19.gd"
 assert sha(q)==sha(accepted)==expected["qa/source-fixtures/a130-fish-s19/native/qa_fish_full_estate_s19.gd"]["sha256"]
 old_assert='ProjectSettings.get_setting("application/run/main_scene")=="res://menu_integrated_a124_farm_life_review.tscn"'
 new_assert='ProjectSettings.get_setting("application/run/main_scene")=="res://menu_integrated_a130_fish_s18_candidate.tscn"'
 q.write_text(replace_once(q.read_text(),old_assert,new_assert))
 # Assert source still exactly unchanged after building review.
 for rel,row in expected.items():assert sha(repo/rel)==row["sha256"],rel
 s19_receipt=json.loads((output/"s19-stage-receipt.json").read_text())
 for rel,row in s19_receipt["installed"].items():
  if rel!="qa_fish_full_estate_s19.gd":assert sha(stage/rel)==row["sha256"],rel
 receipt={"candidate_stage_only":True,"base_r5":recipe["a136_fish_s19_review"]["base_r5_commit"],"accepted_source_commit":recipe["a136_fish_s19_review"]["accepted_source_commit"],"candidate_default_startup":runtime["startup"],"candidate_world":runtime["runtime_world"],"package_id":new["package_id"],"asset_count":len(runtime["assets"]),"canonical_data_preserved":runtime["data"]==current["data"],"canonical_assets_preserved":runtime["assets"]==current["assets"],"runtime_manifest_sha256":sha(current_path),"review_recipe_sha256":sha(recipe_path),"project_sha256":sha(p),"presets_sha256":sha(e),"qa_only_changed_startup_assert_sha256":sha(q),"full_estate_accepted_opt_in_prior":True,"explicit_review_headless_pending":True,"export_pending":True,"save_path":"user://elyfarm-a130-fish-s18-review-save.json"}
 (output/"review-stage-receipt.json").write_text(json.dumps(receipt,indent=2)+"\n")
 print("S19_EXPLICIT_REVIEW_STAGE_READY 815 resources",new["package_id"])
if __name__=="__main__":
 a=argparse.ArgumentParser()
 for name in ("source","stage","output"):a.add_argument("--"+name,required=True)
 args=a.parse_args();run(args.source,args.stage,args.output)
