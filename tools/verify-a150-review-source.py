"""Read-only exact branch and additive lean-stage receipt. No promotion or gate weakening."""
import argparse,copy,hashlib,json,pathlib,subprocess
P=pathlib.Path
BASE="2dec8ab1d2245c1d79e648ec31b449958afd55cb"
BASE_MANIFEST="tools/a136-lean-resource-manifest.json"
MANIFEST="tools/a150-lean-resource-manifest.json"
RECEIPT="tools/a150-review-source-receipt.json"
QA="qa/source-fixtures/a150-runtime/"
ADD={"scripts":["grass_a145_tiller.gd","grass_a150_runtime_adapter.gd"],"shaders":["grass_a145_a74_contact_control.gdshader"],"qa_scripts":["a150_grass_runtime_qa.gd","a150_grass_rejecting_adapter.gd"]}
def git(*args):return subprocess.check_output(["git",*args])
def sha(p):return hashlib.sha256(P(p).read_bytes()).hexdigest()
def check_source():
 r=json.loads(P(RECEIPT).read_text());assert r["base"]==BASE
 actual={line.split("\t",1)[1]:line.split("\t",1)[0] for line in git("diff","--name-status","--no-renames",BASE,"HEAD").decode().splitlines()}
 expected={p:x["status"] for p,x in r["paths"].items()};expected[RECEIPT]="A"
 assert actual==expected,{"actual":actual,"expected":expected}
 assert set(r["paths"])==set(expected)-{RECEIPT}
 for name,x in r["paths"].items():
  p=P(name);assert p.is_file() and sha(p)==x["post_sha256"] and p.stat().st_size==x["bytes"],name
  assert git("rev-parse","HEAD:"+name).decode().strip()==x["post_git_blob"],name
  if x["status"]=="M":assert git("rev-parse",BASE+":"+name).decode().strip()==x["pre_git_blob"],name
 assert git("rev-parse",BASE+":"+BASE_MANIFEST).decode().strip()=="356614936b6fad6e4920fcda9841776e52354c5a"
 assert git("show",BASE+":"+BASE_MANIFEST)==P(BASE_MANIFEST).read_bytes()
 assert git("show",BASE+":native/project.godot")==P("native/project.godot").read_bytes()
 base=json.loads(P(BASE_MANIFEST).read_text());candidate=json.loads(P(MANIFEST).read_text());wanted=copy.deepcopy(base)
 for k,paths in ADD.items():assert not set(paths)&set(base[k]);wanted[k]+=paths
 wanted["a150_grass_review"]={"base":BASE,"accepted_source":"0f36afc9289836f4fc93c1365749097873601bfe","normal_entrypoint":"unchanged","opt_in":"--a150-grass-only","held":"--a150-grass-r5","default":"original","no_assets_added":True,"canonical_asset_count_after_existing_derivatives":815}
 assert candidate==wanted and candidate["assets"]==base["assets"] and candidate["data"]==base["data"] and candidate["startup"]==base["startup"] and candidate["build_identity"]==base["build_identity"]
 return {"base":BASE,"head":git("rev-parse","HEAD").decode().strip(),"diff_exact":actual,"manifest_sha256":sha(MANIFEST),"baseline_manifest_sha256":sha(BASE_MANIFEST),"paths":r["paths"],"added_only_resources":ADD,"assets_source_count_unchanged":len(base["assets"]),"baseline_workflows_unchanged":True,"main_scene":candidate["startup"]}
def check_stage(stage):
 stage=stage.resolve();assert stage.name=="a136-native"
 src=check_source();candidate=json.loads(P(MANIFEST).read_text());runtime=json.loads((stage/"a136-runtime-manifest.json").read_text())
 for k in ["scripts","shaders","scenes","qa_scripts","qa_scenes","startup","runtime_world","build_identity"]:assert runtime[k]==candidate[k],k
 assert len(runtime["assets"])==815 and len(runtime["data"])==len(candidate["data"])+2
 assert "assets/machinery/combine-harvester-exact-a136.scn" in runtime["assets"] and not (stage/"assets/machinery/combine-harvester-lod0.glb").exists()
 assert (stage/runtime["startup"]).is_file() and (stage/"project.godot").read_text().count('run/main_scene="res://'+runtime["startup"]+'"')==1
 required=set(ADD["scripts"]+ADD["shaders"]+ADD["qa_scripts"]+["estate_integrated_a124_farm_life_review.gd","menu_integrated_a124_farm_life_review.gd","a136_default_farmlife_qa.gd"])
 rows={}
 for rel in sorted(required):
  h=sha(P("native")/rel);assert sha(stage/rel)==h,rel;rows[rel]=h
 lock=json.loads(P(QA+"approved-appearance-lock-v1.json").read_text())
 locked={}
 # Exact accepted source asset and script receipts. A145 generator/shader
 # are relocated without byte change; QA adapter intentionally replaced.
 for section in ["grass","sky"]:
  for path,h in lock[section]["source_files_sha256"].items():
   if path.startswith("qa/"):
    if path.endswith("grass_a145_world_adapter.gd"):continue
    rel=path.split("/native/")[-1]
   else:rel=path.removeprefix("native/")
   assert sha(stage/rel)==h,(section,rel)
   locked[rel]=h
 return {"canonical_assets":815,"baseline_canonical_assertions_preserved":True,"runtime_manifest_sha256":sha(stage/"a136-runtime-manifest.json"),"runtime_and_qa_exact":rows,"locked_appearance_exact":locked,"source":src}
if __name__=="__main__":
 a=argparse.ArgumentParser();a.add_argument("--phase",choices=["source","staged"],required=True);a.add_argument("--stage",type=P);a.add_argument("--output",type=P,required=True);x=a.parse_args()
 result=check_source() if x.phase=="source" else check_stage(x.stage)
 x.output.write_text(json.dumps(result,indent=2)+"\n");print("A150_EXACT_"+x.phase.upper()+"_REVIEW_SOURCE_PASS")
