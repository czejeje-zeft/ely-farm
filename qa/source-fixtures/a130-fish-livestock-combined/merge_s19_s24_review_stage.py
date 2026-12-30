"""Merge S24 overlay + exact S19 review metadata into a previously accepted
S19-only stage after canonical metadata restore. Never modify repo sources."""
import argparse,hashlib,json,pathlib,re,shutil
META=("project.godot","export_presets.cfg","a136-runtime-manifest.json")
EXTRA_RUNTIME={"livestock_shop_exposure_s23.gd","poultry_nest_anchors_s23.gd"}
EXTRA_QA={"estate_integrated_a130_livestock_s24_candidate.gd","menu_integrated_a130_livestock_s24_candidate.gd","qa_livestock_prearrival_s24.gd","qa_livestock_prearrival_s24_combined.gd"}
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def desc(p):
 b=p.read_bytes();return {"git_blob":hashlib.sha1(b"blob "+str(len(b)).encode()+b"\0"+b).hexdigest(),"sha256":hashlib.sha256(b).hexdigest(),"bytes":len(b)}
def read(p):return json.loads(p.read_text())
def run(source,stage,out):
 source,stage,out=map(lambda p:pathlib.Path(p).resolve(),(source,stage,out))
 fixture=pathlib.Path(__file__).resolve().parent;repo=source.parent
 assert source.name=="native" and source!=stage and source not in stage.parents and stage not in source.parents
 assert out!=source and source not in out.parents and stage not in out.parents
 r5=out/"canonical-metadata";review=out/"s19-review-metadata";s19=out/"s19-only";s24=out/"s24-stage-receipt.json"
 for n in META:assert sha(stage/n)==sha(r5/n),"canonical stage metadata not restored: "+n
 assert (s19/"EXIT.txt").read_text().strip()=="exit=0"
 prior=read(s19/"proof.json");watch=read(s19/"watchdog.json");sr=read(s19/"review-stage-receipt.json");fr=read(s19/"s19-stage-receipt.json")
 assert prior["actual_full_estate"] and prior["headless"] and prior["actual_menu_new_save_continue"] and prior["actual_source_station_rays"]==12 and prior["model_reconstructed"]
 assert watch["exit_code"]==0 and watch["watchdog"] is None and watch["actual_marker"] and watch["proof_exists"]
 assert sr["candidate_default_startup"]=="menu_integrated_a130_fish_s18_candidate.tscn" and sr["candidate_world"]=="estate_integrated_a130_fish_s18_candidate.tscn"
 for n,key in (("project.godot","project_sha256"),("export_presets.cfg","presets_sha256"),("a136-runtime-manifest.json","runtime_manifest_sha256")):
  assert sha(review/n)==sr[key],"review snapshot "+n
 # Do not recopy S19: accepted S19 overlays are already present. S24 changed
 # the prechecked shared parent, so the original S19 preimage gate must not rerun.
 assert fr["stage_only"] and fr["assets"]==815 and fr["canonical_combine_preserved"]
 for name,row in fr["installed"].items():
  if name=="qa_fish_full_estate_s19.gd":
   assert sha(stage/name)==sr["qa_only_changed_startup_assert_sha256"]
  else:assert sha(stage/name)==row["sha256"],"S19 installed altered "+name
 l=read(s24);assert l["stage_only"] and l["assets"]==815 and l["canonical_combine_preserved"] and l["default_and_manifest_unchanged"] and l["arrival_gate_unchanged"]
 lsrc=fixture.parent/"a130-livestock-s24"
 assert l["installed"]==read(lsrc/"source-manifest.json")
 for path,row in l["installed"].items():
  p=stage/pathlib.Path(path).name
  assert desc(p)==row,"S24 installed "+path
 # Verify exact derived combined QA variant from known archived S24 base.
 q=read(fixture/"s24-combined-qa-manifest.json")
 base=stage/"qa_livestock_prearrival_s24.gd"
 assert desc(base)==q["base_s24_script"]
 code=base.read_text()
 for old,new in q["replacements"]:
  assert code.count(old)==1,"S24 QA preimage replacement"
  code=code.replace(old,new)
 variant=fixture/"native/qa_livestock_prearrival_s24_combined.gd"
 assert code.encode()==variant.read_bytes()
 for name,row in q["combined_qa_scripts"].items():
  p=fixture/"native"/name;target=stage/name
  assert desc(p)==row and not target.exists(),name
  shutil.copy2(p,target);assert desc(target)==row
 old=read(r5/"a136-runtime-manifest.json");rv=read(review/"a136-runtime-manifest.json")
 recipe_path=repo/"tools/a136-fish-livestock-s24-review-lean-resource-manifest.json";recipe=read(recipe_path)
 source_recipe=read(repo/"tools/a136-fish-s19-review-lean-resource-manifest.json")
 assert recipe["assets"]==source_recipe["assets"] and recipe["data"]==source_recipe["data"] and recipe["shaders"]==source_recipe["shaders"]
 assert recipe["startup"]==source_recipe["startup"]==rv["startup"] and recipe["runtime_world"]==source_recipe["runtime_world"]==rv["runtime_world"]
 assert recipe["build_identity"]==source_recipe["build_identity"]==rv["build_identity"]
 assert set(recipe["scripts"])==set(rv["scripts"])|EXTRA_RUNTIME and recipe["scenes"]==rv["scenes"]
 assert set(recipe["qa_scripts"])==set(rv["qa_scripts"])|EXTRA_QA
 assert set(recipe["qa_scenes"])==set(rv["qa_scenes"])|{n.replace(".gd",".tscn") for n in EXTRA_QA}
 assert len(rv["assets"])==815 and rv["assets"]==old["assets"] and rv["data"]==old["data"]
 assert rv["a136r3_exact_combine_bake"]==old["a136r3_exact_combine_bake"]
 # Runtime paths must all exist. Historical baseline QA paths are tracked
 # source and export exclusions, not copied by the exact lean runtime stage.
 # Require every explicitly staged new QA path from S19/S24, not the excluded
 # baseline list (observed CI 52674729756 failed at a136_default_farmlife_qa.gd).
 for name in recipe["scripts"]+recipe["scenes"]:assert (stage/name).is_file(),name
 staged_qa=set(recipe["qa_scripts"])-set(old["qa_scripts"])
 staged_qa|=set(recipe["qa_scenes"])-set(old["qa_scenes"])
 for name in sorted(staged_qa):assert (stage/name).is_file(),name
 result=recipe.copy()
 for key in ("assets","data","a136r3_exact_combine_bake"):result[key]=rv[key]
 # S19 exact reviewed default and package; add exclusions for standalone S24
 # menu/world and both QA routes so these cannot enter product export.
 shutil.copy2(review/"project.godot",stage/"project.godot")
 cfg=(review/"export_presets.cfg").read_text()
 excluded=['lean_check_a136.gd','a136-runtime-manifest.json']+result["qa_scripts"]+result["qa_scenes"]
 cfg,n=re.subn(r'(?m)^exclude_filter=.*$', 'exclude_filter="'+','.join(excluded)+'"',cfg)
 assert n==2 and cfg.count('include_filter="*.json,*.bin,*.le18,*.txt"')==2 and "id.elyfarm.estate.a136.fishs19review" in cfg
 (stage/"export_presets.cfg").write_text(cfg);(stage/"a136-runtime-manifest.json").write_text(json.dumps(result))
 # Keep exact R5 source untouched. Revalidate all S24 affected sources.
 for path,row in l["exact_r5_preimages"].items():
  assert desc(source/pathlib.Path(path).name)==row,"source changed "+path
 for path,row in l["installed"].items():
  assert desc(stage/pathlib.Path(path).name)==row,"merged S24 source changed "+path
 for name,row in fr["installed"].items():
  if name!="qa_fish_full_estate_s19.gd":assert sha(stage/name)==row["sha256"]
 receipt={"stage_only":True,"source_s19_review_first":True,"startup":result["startup"],"runtime_world":result["runtime_world"],"package_id":result["build_identity"]["package_id"],"assets":len(result["assets"]),"canonical_assets_and_data_preserved":True,"s24_stage_source_exact":True,"s19_installed_source_exact":True,"s24_same_product_QA_sha256":sha(variant),"explicit_review_package_unchanged":True,"qa_excluded":sorted(EXTRA_QA|{n.replace(".gd",".tscn") for n in EXTRA_QA}),"runtime_manifest_sha256":sha(stage/"a136-runtime-manifest.json"),"project_sha256":sha(stage/"project.godot"),"presets_sha256":sha(stage/"export_presets.cfg"),"combined_native_headless_pending":True,"export_pending":True}
 (out/"combined-stage-receipt.json").write_text(json.dumps(receipt,indent=2)+"\n")
 print("S19_S24_COMBINED_STAGE_READY 815",receipt["startup"])
if __name__=="__main__":
 a=argparse.ArgumentParser()
 for name in ("source","stage","out"):a.add_argument("--"+name,required=True)
 args=a.parse_args();run(args.source,args.stage,args.out)
