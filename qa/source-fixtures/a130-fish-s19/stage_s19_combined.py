"""Apply source-only S18+S19 overlay to a disposable canonical R5 stage.
Never modify native repository checkout, manifest/default, or user's saves."""
import argparse,hashlib,json,pathlib,shutil,subprocess
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def run(source,stage,fixture,receipt):
 source,stage,fixture=(pathlib.Path(x).resolve() for x in (source,stage,fixture))
 assert source.is_dir() and stage.is_dir() and source!=stage and source not in stage.parents
 project=stage/"project.godot";rm=stage/"a136-runtime-manifest.json"
 rm_sha=sha(rm);project_sha=sha(project)
 runtime=json.loads(rm.read_text())
 assert len(runtime["assets"])==815 and runtime["startup"]=="menu_integrated_a124_farm_life_review.tscn"
 assert 'run/main_scene="res://menu_integrated_a124_farm_life_review.tscn"' in project.read_text()
 assert "assets/machinery/combine-harvester-exact-a136.scn" in runtime["assets"] and not (stage/"assets/machinery/combine-harvester-lod0.glb").exists()
 assert (stage/"assets/farm-import-attestation/combine-exact-a136.json").is_file()
 assert (stage/"assets/farm-import-attestation/combine-exact-a136-platforms.json").is_file()
 pre=json.loads((fixture/"r5-preimages.json").read_text())
 for path,row in pre.items():
  p=source/pathlib.Path(path).name;target=stage/pathlib.Path(path).name
  assert p.is_file() and p.stat().st_size==row["bytes"] and sha(p)==row["sha256"],"repo preimage "+path
  assert target.is_file() and target.stat().st_size==row["bytes"] and sha(target)==row["sha256"],"stage preimage "+path
  git_blob=subprocess.check_output(["git","hash-object",str(p)],text=True).strip()
  assert git_blob==row["git_blob"],"git blob "+path
 files=json.loads((fixture/"source-manifest.json").read_text())
 copied=[]
 for name,row in files.items():
  p=fixture/"native"/name
  assert p.is_file() and p.stat().st_size==row["bytes"] and sha(p)==row["sha256"],name
  target=stage/name
  if name in ("fish_feed_a52.gd","sim_economy_catalog_s4.gd"):
   assert sha(target)==pre["native/"+name]["sha256"]
  else:
   assert not target.exists(),name+" already in stage"
  copied.append((p,target,row))
 for p,target,row in copied:
  shutil.copy2(p,target);assert sha(target)==row["sha256"]
 assert sha(rm)==rm_sha and sha(project)==project_sha
 for path,row in pre.items():
  assert sha(source/pathlib.Path(path).name)==row["sha256"]
  if pathlib.Path(path).name not in ("fish_feed_a52.gd","sim_economy_catalog_s4.gd"):
   assert sha(stage/pathlib.Path(path).name)==row["sha256"]
 r={"exact_r5_preimages":pre,"installed":files,"stage_only":True,"default_and_manifest_unchanged":True,"assets":815,"canonical_combine_preserved":True,"full_world_pending":True}
 pathlib.Path(receipt).write_text(json.dumps(r,indent=2)+"\n")
 print("S19_COMBINED_DISPOSABLE_STAGE_READY 815 resources",len(files),"source files")
if __name__=="__main__":
 p=argparse.ArgumentParser()
 for x in ("source","stage","fixture","receipt"):p.add_argument("--"+x,required=True)
 a=p.parse_args();run(a.source,a.stage,a.fixture,a.receipt)
