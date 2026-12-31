"""Exact QA-only repair for the proven R2 stale ground_macro import.
Never modifies source image, sidecar settings, production files or other textures."""
import argparse,hashlib,json,re
from pathlib import Path
RAW_SHA="0a4963611054183472ce10244484dfaeca1f504806678c33d0653a47a852a6a6"
SIDE_STALE="acef9d9b85febd88fda378b7ca1988e5105cb9eb609cea528dca259000f98e19"
SIDE_GOOD="ea47220419e190f86454836046d7c2690f4a0dc91ece79c6957fbe80a1dba02e"
PREFIX=".godot/imported/ground-real.jpg-4e4d609b751faa46b7bf76e89cc9574c"
STALE={PREFIX+".ctex":"c572875eedffcaea8f4f206983aeec4816918468e43277dbbad892ecbdce2b25"}
GOOD={PREFIX+".s3tc.ctex":"5c08b34d45c776c0f2f8f0cb7511f22d752ce6f233e3e31a60ffe396972dd746",PREFIX+".etc2.ctex":"4d4b9a2edb3a6e26851de3ab952d747b576024464f77537e70963ca056742330"}
def sha(path):
 assert path.is_file() and not path.is_symlink(),path
 return hashlib.sha256(path.read_bytes()).hexdigest()
def main(stage,phase,out):
 stage=stage.resolve()
 assert stage.name=="a138-tiny-native" and stage.is_dir(),stage
 raw=stage/"assets/generated/world/ground-real.jpg"
 side=stage/"assets/generated/world/ground-real.jpg.import"
 assert raw.stat().st_size==1057746 and sha(raw)==RAW_SHA
 side_hash=sha(side);s=side.read_text()
 assert "compress/mode=2" in s and "process/size_limit=2048" in s and "mipmaps/generate=true" in s and "detect_3d/compress_to=0" in s
 dest=json.loads(re.search(r"(?m)^dest_files=(\[.*\])$",s).group(1))
 assert all(q.startswith("res://.godot/imported/") for q in dest)
 rel=[q.removeprefix("res://") for q in dest]
 if side_hash==SIDE_GOOD:
  expected=GOOD;action="already_exact"
 elif side_hash==SIDE_STALE and phase=="repair":
  expected=STALE;action="invalidate_exact_stale_only"
 else:raise AssertionError(f"unknown/mismatched ground_macro sidecar for {phase}: {side_hash}")
 assert len(rel)==len(expected) and set(rel)==set(expected),rel
 observed={q:sha(stage/q) for q in rel}
 assert observed==expected,observed
 report={"phase":phase,"action":action,"source_sha256":RAW_SHA,"sidecar_sha256":side_hash,"payloads_before":observed,"removed":[],"source_unchanged":True}
 if action=="invalidate_exact_stale_only":
  stale_path=stage/next(iter(STALE))
  cache=stage/".godot/editor/filesystem_cache10"
  assert stale_path.parent==stage/".godot/imported" and not stale_path.parent.is_symlink()
  assert cache.parent==stage/".godot/editor" and not cache.parent.is_symlink()
  cache_hash=sha(cache)
  stale_path.unlink();cache.unlink()
  assert not stale_path.exists() and not cache.exists()
  report["removed"]=[next(iter(STALE)),".godot/editor/filesystem_cache10"]
  report["removed_editor_cache_sha256"]=cache_hash
 assert sha(raw)==RAW_SHA and sha(side)==side_hash
 out.write_text(json.dumps(report,indent=2)+"\n")
 print("A151_GROUND_MACRO_EXACT_CACHE_REPAIR",phase,action)
if __name__=="__main__":
 p=argparse.ArgumentParser()
 p.add_argument("--stage",type=Path,required=True)
 p.add_argument("--phase",choices=("repair","verify"),required=True)
 p.add_argument("--out",type=Path,required=True)
 a=p.parse_args();main(a.stage,a.phase,a.out)
