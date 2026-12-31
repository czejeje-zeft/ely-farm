"""Exact ephemeral seven-path overlay. Never run in the detached source checkout."""
import argparse, hashlib, json, pathlib, subprocess, shutil
P=pathlib.Path
p=argparse.ArgumentParser()
p.add_argument("mode",choices=["apply","restore"])
p.add_argument("--stage",type=P,required=True)
p.add_argument("--backup",type=P,required=True)
p.add_argument("--overlay",type=P,required=True)
a=p.parse_args()
stage=a.stage.resolve(); backup=a.backup.resolve(); overlay=a.overlay.resolve()
assert not (stage/".git").exists() and stage.name=="a136-native"
assert stage not in backup.parents and backup not in stage.parents and backup!=stage
pins=json.loads((overlay/"source-patch-receipt-d57.json").read_text())
assert pins["base"]=="d57fd9e58dd77b5d502a79bb0fd5d5e581d05c79"
assert len(pins["pins"])==7 and all(P(n).name==n for n in pins["pins"])
snapshot=stage/"qa/world-light/world_light_snapshot.gd"
def git_blob(path):
 b=path.read_bytes();return hashlib.sha1(b"blob "+str(len(b)).encode()+b"\0"+b).hexdigest()
def sha(path):return hashlib.sha256(path.read_bytes()).hexdigest()
snap_sha="ae6aabdaef3aaf4903e828ea0a035a8b0d09b05cdb1bf849be9183ff929bb302"
receipt=backup/"receipt.json"
if a.mode=="apply":
 assert sha(overlay/"world_light_snapshot.gd")==snap_sha
 assert not snapshot.exists() and not backup.exists()
 for n,v in pins["pins"].items():assert git_blob(stage/n)==v["original"],n
 (backup/"original").mkdir(parents=True)
 (backup/"candidate/native").mkdir(parents=True)
 for n in pins["pins"]:
  shutil.copy2(stage/n,backup/"original"/n)
  shutil.copy2(stage/n,backup/"candidate/native"/n)
 patch=(overlay/"qa-only-proposal-d57.diff").resolve()
 for extra in (["--check"],[]):
  subprocess.run(["git","apply","--no-index",*extra,str(patch)],cwd=backup/"candidate",check=True)
 for n,v in pins["pins"].items():assert git_blob(backup/"candidate/native"/n)==v["candidate"],n
 assert set(x.name for x in (backup/"candidate/native").iterdir())==set(pins["pins"])
 receipt.write_text(json.dumps({"phase":"verified_before_copy","pins":pins["pins"],"snapshot_sha":snap_sha},indent=2))
 for n,v in pins["pins"].items():shutil.copy2(backup/"candidate/native"/n,stage/n)
 snapshot.parent.mkdir(parents=True,exist_ok=True)
 shutil.copy2(overlay/"world_light_snapshot.gd",snapshot)
 for n,v in pins["pins"].items():assert git_blob(stage/n)==v["candidate"],n
 assert sha(snapshot)==snap_sha
 receipt.write_text(json.dumps({"phase":"applied","pins":pins["pins"],"snapshot_sha":snap_sha},indent=2))
 print("EXACT_QA_AUTHORITY_OVERLAY_APPLIED",receipt)
else:
 assert receipt.exists()
 prior=json.loads(receipt.read_text())
 assert prior["phase"] in ("verified_before_copy","applied")
 for n,v in pins["pins"].items():
  assert git_blob(backup/"original"/n)==v["original"],n
  assert git_blob(stage/n) in {v["original"],v["candidate"]},n
 if snapshot.exists():assert sha(snapshot)==snap_sha
 for n,v in pins["pins"].items():shutil.copy2(backup/"original"/n,stage/n)
 if snapshot.exists():snapshot.unlink()
 # Godot may generate exactly this UID sidecar in the previously absent path.
 uid=snapshot.with_suffix(".gd.uid")
 if uid.exists():uid.unlink()
 for n,v in pins["pins"].items():assert git_blob(stage/n)==v["original"],n
 receipt.write_text(json.dumps({"phase":"restored_exact","pins":pins["pins"],"snapshot_removed":not snapshot.exists()},indent=2))
 print("EXACT_QA_AUTHORITY_OVERLAY_RESTORED",receipt)
