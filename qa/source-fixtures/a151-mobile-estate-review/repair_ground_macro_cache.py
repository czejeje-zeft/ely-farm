"""Exact full-stage ground_macro UID/payload gate. No mutations of source,
sidecar, UID, payload or editor cache. Unknown state fails closed.
Godot creates the source UID from project name+absolute resource path+MD5;
full native source and tiny fixture therefore have distinct sidecar SHA.
The exact full-stage hash below was reproduced from native source import,
copy2 and original generic pre-tune, matching the R1 held artifact exactly.
"""
import argparse,hashlib,json,re
from pathlib import Path
RAW_SHA="0a4963611054183472ce10244484dfaeca1f504806678c33d0653a47a852a6a6"
FULL_SIDE_GOOD="f66b7f87b25441b64b3c658386d2845784a11e4f65e23717baf0645f184a92a0"
SOURCE_UID="uid://b8ynmrth6ji6l"
PREFIX=".godot/imported/ground-real.jpg-4e4d609b751faa46b7bf76e89cc9574c"
GOOD={PREFIX+".s3tc.ctex":"5c08b34d45c776c0f2f8f0cb7511f22d752ce6f233e3e31a60ffe396972dd746",PREFIX+".etc2.ctex":"4d4b9a2edb3a6e26851de3ab952d747b576024464f77537e70963ca056742330"}
def sha(path):
 assert path.is_file() and not path.is_symlink(),path
 return hashlib.sha256(path.read_bytes()).hexdigest()
def main(stage,phase,out):
 stage=stage.resolve()
 assert stage.name=="a136-native" and stage.is_dir(),stage
 raw=stage/"assets/generated/world/ground-real.jpg"
 side=stage/"assets/generated/world/ground-real.jpg.import"
 assert raw.stat().st_size==1057746 and sha(raw)==RAW_SHA
 side_hash=sha(side);s=side.read_text()
 # Both existing workflow phases are verification-only in the full stage.
 # Never normalize UID, rewrite sidecar, delete good cache or accept wildcard.
 assert side_hash==FULL_SIDE_GOOD,f"unknown/mismatched full-stage ground_macro sidecar {phase}: {side_hash}"
 assert re.search(r'(?m)^uid="([^"]+)"$',s).group(1)==SOURCE_UID
 assert "compress/mode=2" in s and "process/size_limit=2048" in s and "mipmaps/generate=true" in s and "detect_3d/compress_to=0" in s
 dest=json.loads(re.search(r"(?m)^dest_files=(\[.*\])$",s).group(1))
 assert all(q.startswith("res://.godot/imported/") for q in dest)
 rel=[q.removeprefix("res://") for q in dest]
 assert len(rel)==len(GOOD) and set(rel)==set(GOOD),rel
 observed={q:sha(stage/q) for q in rel}
 assert observed==GOOD,observed
 assert sha(raw)==RAW_SHA and sha(side)==side_hash
 report={"phase":phase,"action":"already_exact_full_stage_uid","source_sha256":RAW_SHA,"source_uid":SOURCE_UID,"sidecar_sha256":side_hash,"payloads_before":observed,"removed":[],"source_unchanged":True,"verify_only":True,"no_uid_rewrite":True,"prior_failed_full_stage_sidecar_sha_exact":True}
 out.write_text(json.dumps(report,indent=2)+"\n")
 print("A151_GROUND_MACRO_EXACT_FULL_STAGE_UID_VERIFIED",phase)
if __name__=="__main__":
 p=argparse.ArgumentParser()
 p.add_argument("--stage",type=Path,required=True)
 p.add_argument("--phase",choices=("repair","verify"),required=True)
 p.add_argument("--out",type=Path,required=True)
 a=p.parse_args();main(a.stage,a.phase,a.out)
