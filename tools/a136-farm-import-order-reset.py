"""Reproduce R4 fresh farm-only import-sidecar ordering on isolated A136 stage.
No asset, source metadata, project or other stage metadata is modified.
This is a staging experiment, never a fingerprint acceptance bypass.
"""
from pathlib import Path
import argparse,hashlib,json,os
R4_MANIFEST_SHA="a79920d08a6a7a56a78b918bc23c6d2c0f58f033b742002ccb97957fd3f16604"
def sha(path):
 with path.open("rb") as f:return hashlib.file_digest(f,"sha256").hexdigest()
def optional_sha(path):
 if not path.exists():return None
 assert path.is_file() and not path.is_symlink(),path
 return sha(path)
def reset(source,stage,manifest,runner,expected_sha=R4_MANIFEST_SHA,expected_count=38):
 source=source.resolve();stage=stage.resolve();runner=runner.resolve()
 assert stage.parent==runner and stage.name=="a136-native" and stage!=source and not stage.is_relative_to(source) and not source.is_relative_to(stage)
 assert (stage/"project.godot").is_file() and not (stage/".godot").exists(),"Stage is not fresh before first import"
 assert sha(manifest)==expected_sha,"Unexpected exact R4 manifest"
 m=json.loads(manifest.read_text());paths=m["assets_add"]
 assert len(paths)==expected_count and len(set(paths))==expected_count
 rows=[]
 for rel in paths:
  q=Path(rel);assert not q.is_absolute() and ".." not in q.parts and q.parts[0]=="assets" and q.suffix in (".glb",".png"),rel
  rec=m["sources"]["native/"+rel]
  assert rec["kind"]=="asset" and rec["base_git_blob"] is None
  raw=rec["final_sha256"]
  src=source/q;dst=stage/q
  assert src.is_file() and dst.is_file() and not src.is_symlink() and not dst.is_symlink()
  assert src.resolve().is_relative_to(source) and dst.resolve().is_relative_to(stage)
  assert sha(src)==raw and sha(dst)==raw,("R4 raw asset changed",rel)
  sm=Path(str(src)+".import");dm=Path(str(dst)+".import")
  rows.append({"path":rel,"raw_sha256":raw,"source_import_sha256":optional_sha(sm),"copied_stage_import_sha256":optional_sha(dm),"sidecar":dm})
 # All 38 raw assets validated before touching any metadata.
 for row in rows:
  dm=row.pop("sidecar")
  assert optional_sha(dm)==row["copied_stage_import_sha256"],("Metadata raced",str(dm))
  if row["copied_stage_import_sha256"] is not None:dm.unlink()
  row["removed"]=row["copied_stage_import_sha256"] is not None
 for row in rows:
  rel=row["path"];src=source/rel;dst=stage/rel
  assert sha(src)==row["raw_sha256"] and sha(dst)==row["raw_sha256"]
  assert optional_sha(Path(str(src)+".import"))==row["source_import_sha256"]
  assert not Path(str(dst)+".import").exists()
 assert not (stage/".godot").exists()
 return {"manifest_sha256":expected_sha,"raw_assets_verified":expected_count,"removed_count":sum(x["removed"] for x in rows),"already_absent_count":sum(not x["removed"] for x in rows),"source_raw_and_metadata_unchanged":True,"stage_raw_unchanged":True,"stage_godot_cache_absent":True,"rows":rows,"fingerprint_approval":False}
def main():
 p=argparse.ArgumentParser()
 for k in ("source","stage","overlay-manifest","receipt"):p.add_argument("--"+k,type=Path,required=True)
 a=p.parse_args();r=reset(a.source,a.stage,a.overlay_manifest,Path(os.environ["RUNNER_TEMP"]))
 a.receipt.write_text(json.dumps(r,indent=2)+"\n")
 print("A136_R4_FARM_IMPORT_ORDER_RESET_PASS",r["raw_assets_verified"],r["removed_count"],r["already_absent_count"])
if __name__=="__main__":main()
