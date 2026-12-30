"""Exact opt-in A145 shader/QA copy into canonical R5 disposable stage."""
import argparse,hashlib,json,pathlib,shutil,subprocess
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def run(source,stage,fixture,output):
 source,stage,fixture,output=map(lambda x:pathlib.Path(x).resolve(),(source,stage,fixture,output))
 assert source.is_dir() and stage.is_dir() and source!=stage and source not in stage.parents and stage not in source.parents
 assert output.parent.is_dir() and not output.exists() and stage not in output.parents and source not in output.parents
 pre=json.loads((fixture/"r5-preimages.json").read_text())
 for name,r in pre.items():
  p=source/pathlib.Path(name).name;t=stage/p.name
  assert p.is_file() and t.is_file() and sha(p)==sha(t)==r["sha256"] and p.stat().st_size==t.stat().st_size==r["bytes"],name
  assert subprocess.check_output(["git","hash-object",str(p)],text=True).strip()==r["git_blob"],name
 runtime=stage/"a136-runtime-manifest.json";project=stage/"project.godot";rtsha=sha(runtime);psha=sha(project)
 m=json.loads(runtime.read_text());assert len(m["assets"])==815 and m["startup"]=="menu_integrated_a124_farm_life_review.tscn"
 assert "assets/machinery/combine-harvester-exact-a136.scn" in m["assets"] and not (stage/"assets/machinery/combine-harvester-lod0.glb").exists()
 assets=json.loads((fixture/"hdr-preimages.json").read_text())
 for path,row in assets.items():
  p=stage/path;assert path in m["assets"] and p.is_file() and sha(p)==row["sha256"],path
  assert (stage/(path+".import")).is_file(),path
 rows=json.loads((fixture/"source-manifest.json").read_text())
 for path,row in rows.items():
  p=fixture/"native"/path;t=stage/path
  assert p.is_file() and p.stat().st_size==row["bytes"] and sha(p)==row["sha256"] and not t.exists(),path
 for path,row in rows.items():shutil.copy2(fixture/"native"/path,stage/path)
 for name,row in pre.items():assert sha(source/pathlib.Path(name).name)==sha(stage/pathlib.Path(name).name)==row["sha256"]
 assert sha(runtime)==rtsha and sha(project)==psha
 output.write_text(json.dumps({"stage_only":True,"exact_R5_source":pre,"exact_HDR":assets,"installed":rows,"canonical_assets":815,"original_manifest_and_project_preserved":True,"actual_native_pending":True},indent=2)+"\n")
 print("A145_EXACT_WATER_QA_STAGE_READY 815",len(rows),"QA files")
if __name__=="__main__":
 a=argparse.ArgumentParser()
 for n in ("source","stage","fixture","output"):a.add_argument("--"+n,required=True)
 x=a.parse_args();run(x.source,x.stage,x.fixture,x.output)
