"""Exact stage-derived canonical combine scene and platform texture pack checks."""
import argparse,hashlib,importlib.util,json,mmap,shutil,tempfile,zipfile
from pathlib import Path
RAW="assets/machinery/combine-harvester-lod0.glb"
BAKE="assets/machinery/combine-harvester-exact-a136.scn"
REC="assets/farm-import-attestation/combine-exact-a136.json"
TEX="assets/farm-import-attestation/combine-exact-a136-platforms.json"
RAW_SHA="7fb5e84f802dddf2f7b4917384b2857a4fb531c80cfbe0e8ed112c997d043515"
FINGERPRINT="9f6e187144cd219942fec9c82715b04651c932856e4ff801c1f1c837b33b26a7"
def sha(x):return hashlib.sha256(x).hexdigest()
def parser():
 p=Path(__file__).with_name("a131-package-texture-attestation.py")
 spec=importlib.util.spec_from_file_location("pack",p);m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m);return m
def validate(stage,index,read,fmt):
 rb=(stage/REC).read_bytes();tb=(stage/TEX).read_bytes();r=json.loads(rb);t=json.loads(tb)
 assert r["raw_sha"]==RAW_SHA and r["source_fingerprint"]["fingerprint"]==FINGERPRINT and r["baked_scene"]=="res://"+BAKE
 assert r["source_fingerprint"]=={"fingerprint":FINGERPRINT,"nodes":36,"meshes":19,"triangles":45836,"material_slots":31}
 assert not (stage/RAW).exists() and not (stage/(RAW+".import")).exists()
 assert not any("combine-harvester-lod0.glb" in n for n in index), "old raw/remap/imported combine duplicate"
 assert BAKE in index and REC in index and TEX in index
 scene=read(BAKE)
 assert read(REC)==rb and read(TEX)==tb and sha(scene)==sha((stage/BAKE).read_bytes())==r["baked_source_sha"]
 rows=t[fmt];assert len(rows)==5 and set(rows)==set(r["source_texture_sha"])
 payloads={}
 for path,v in rows.items():
  source=path.removeprefix("res://");payload=v["payload"].removeprefix("res://")
  assert payload in index and source+".import" in index and sha(read(payload))==sha((stage/payload).read_bytes())==v["payload_sha"]
  assert payload.endswith("."+fmt+".ctex") and payload in read(source+".import").decode()
  payloads[source]={"payload":payload,"sha256":v["payload_sha"],"decoded_rgba":v["rgba"]}
 return {"canonical_scene_sha":r["baked_source_sha"],"canonical_scene_bytes":len(scene),"source_raw_sha":RAW_SHA,"semantic_fingerprint":FINGERPRINT,"exact_stage_receipts":True,"no_old_raw_or_imported_scene":True,"platform":fmt,"platform_payloads":payloads}
def pck(stage,path,fmt):
 with path.open("rb") as f,mmap.mmap(f.fileno(),0,access=mmap.ACCESS_READ) as b:
  ix=parser().pck_index(b)
  def read(n):
   lo,sz,flags=ix[n];assert flags==0;return b[lo:lo+sz]
  return validate(stage,ix,read,fmt)
def apk(stage,path):
 with zipfile.ZipFile(path) as z:
  ix={}
  for x in z.infolist():
   if x.filename.startswith("assets/"):
    n=x.filename.removeprefix("assets/");assert n not in ix;ix[n]=x
  if REC in ix:return validate(stage,ix,lambda n:z.read(ix[n]),"etc2")
  hits=[]
  for x in z.infolist():
   if not x.filename.endswith(".pck"):continue
   with tempfile.TemporaryDirectory() as d:
    p=Path(d)/"embedded.pck"
    with z.open(x) as f,p.open("wb") as g:shutil.copyfileobj(f,g)
    try:hits.append(pck(stage,p,"etc2"))
    except (AssertionError,ValueError):continue
  assert len(hits)==1;return hits[0]
if __name__=="__main__":
 p=argparse.ArgumentParser();p.add_argument("--stage",required=True,type=Path);p.add_argument("--windows",type=Path);p.add_argument("--android",type=Path);p.add_argument("--android-pck",type=Path);p.add_argument("--output",required=True,type=Path);a=p.parse_args();out={}
 if a.windows:out["windows"]=pck(a.stage,a.windows,"s3tc")
 if a.android:out["android"]=apk(a.stage,a.android)
 if a.android_pck:out["android_pck_fixture"]=pck(a.stage,a.android_pck,"etc2")
 assert out;a.output.write_text(json.dumps(out,indent=2));print("A136R3_EXACT_CANONICAL_COMBINE_PACKAGE_PASS",list(out))
