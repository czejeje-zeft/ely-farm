"""Read-only exact A151 branch/stage additions; canonical A136 815 unchanged."""
import argparse,copy,hashlib,json,pathlib,subprocess
P=pathlib.Path
BASE="2c6c535dec0a29f013d0c6e8c7c61855032ec57f"
BM="tools/a150-lean-resource-manifest.json";CM="tools/a151-lean-resource-manifest.json";R="tools/a151-review-source-receipt.json"
FIX="qa/source-fixtures/a151-terrain-runtime/"
ADD={"scripts":["terrain_a151_r5_native_adapter.gd","terrain_a151_r5_runtime.gd"],"qa_scripts":["a151_grass_r5_runtime_qa.gd"]}
def git(*args):return subprocess.check_output(["git",*args])
def sha(p):return hashlib.sha256(P(p).read_bytes()).hexdigest()
def source():
 r=json.loads(P(R).read_text());assert r["base"]==BASE
 actual={l.split("\t",1)[1]:l.split("\t",1)[0] for l in git("diff","--name-status","--no-renames",BASE,"HEAD").decode().splitlines()}
 expected={p:x["status"] for p,x in r["paths"].items()};expected[R]="A";assert actual==expected,(actual,expected)
 for n,x in r["paths"].items():
  p=P(n);assert sha(p)==x["post_sha256"] and p.stat().st_size==x["bytes"] and git("rev-parse","HEAD:"+n).decode().strip()==x["post_git_blob"],n
  if x["status"]=="M":assert git("rev-parse",BASE+":"+n).decode().strip()==x["pre_git_blob"],n
 assert git("rev-parse",BASE+":"+BM).decode().strip()=="323df3e3f82d41d1b30dfa1b7cf96e08925aa95c"
 assert git("show",BASE+":"+BM)==P(BM).read_bytes()
 old=json.loads(P(BM).read_text());new=json.loads(P(CM).read_text());wanted=copy.deepcopy(old)
 for k,v in ADD.items():assert not set(v)&set(wanted[k]);wanted[k]+=v
 wanted["a151_terrain_review"]={"base":BASE,"accepted_r5_binding_sha256":"de1d98fbe136dccf7af4377286ac41bf36a6a7e5253ff6126692e0d24c3b593d","normal_entrypoint":"unchanged","opt_in":"--a151-grass-r5","default":"original","canonical_asset_count_after_existing_derivatives":815,"raw_payload_and_extension_receipt":"separate build-time staging","physical_android_held":True}
 assert wanted==new and old["assets"]==new["assets"] and old["data"]==new["data"] and old["build_identity"]==new["build_identity"]
 assert git("show",BASE+":native/project.godot")==P('native/project.godot').read_bytes()
 return {"base":BASE,"head":git("rev-parse","HEAD").decode().strip(),"diff_exact":actual,"manifest_sha256":sha(CM),"paths":r["paths"],"added_scripts_only":ADD,"baseline_workflows_and_main_scene_unchanged":True}
def staged(stage):
 stage=stage.resolve();assert stage.name=="a136-native";s=source()
 m=json.loads((stage/"a136-runtime-manifest.json").read_text());c=json.loads(P(CM).read_text())
 for k in ["scripts","qa_scripts","shaders","scenes","qa_scenes","startup","runtime_world","build_identity"]:assert m[k]==c[k],k
 assert len(m["assets"])==815 and len(m["data"])==len(c["data"])+2
 assert "assets/machinery/combine-harvester-exact-a136.scn" in m["assets"] and not (stage/"assets/machinery/combine-harvester-lod0.glb").exists()
 receipt=json.loads((stage/"assets/terrain-a151/staging-receipt.json").read_text())
 assert receipt["canonical_assets_unchanged"]==815 and receipt["canonical_runtime_manifest_sha256"]==sha(stage/"a136-runtime-manifest.json") and receipt["exact_accepted_binding_sha256"]=="de1d98fbe136dccf7af4377286ac41bf36a6a7e5253ff6126692e0d24c3b593d"
 for n,v in {**receipt["raw_payloads"],**receipt["extension_files"]}.items():assert sha(stage/n)==v["sha256"] and (stage/n).stat().st_size==v["bytes"],n
 assert len(receipt["raw_payloads"])==11 and len(receipt["extension_files"])==14 and not receipt["runtime_network"]
 rows={}
 for n in ADD["scripts"]+ADD["qa_scripts"]+["estate_integrated_a124_farm_life_review.gd","menu_integrated_a124_farm_life_review.gd","a136_default_farmlife_qa.gd","a150_grass_rejecting_adapter.gd","grass_a150_runtime_adapter.gd","grass_a145_tiller.gd","grass_a145_a74_contact_control.gdshader"]:
  h=sha(P("native")/n);assert sha(stage/n)==h,n;rows[n]=h
 lock=json.loads(P("qa/source-fixtures/a150-runtime/approved-appearance-lock-v1.json").read_text())
 for section in ["grass","sky"]:
  for n,h in lock[section]["source_files_sha256"].items():
   if n.startswith("qa/"):
    if n.endswith("grass_a145_world_adapter.gd"):continue
    rel=n.split("/native/")[-1]
   else:rel=n.removeprefix("native/")
   assert sha(stage/rel)==h,(section,rel)
 return {"source":s,"canonical_assets":815,"offline_extension_raw_receipt":receipt,"exact_stage_sources":rows}
if __name__=="__main__":
 a=argparse.ArgumentParser();a.add_argument("--phase",required=True,choices=["source","staged"]);a.add_argument("--stage",type=P);a.add_argument("--output",type=P,required=True);x=a.parse_args()
 r=source() if x.phase=="source" else staged(x.stage);x.output.write_text(json.dumps(r,indent=2)+"\n");print("A151_EXACT_"+x.phase.upper()+"_SOURCE_PASS")
