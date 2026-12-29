"""Exact S14 imported farm scene pack evidence, not a claim of native execution.
Reuse verified A131 GODOT4.8 PCK index, check stage GLB raw source SHA, original
receipt and import remap. No raw GLB duplication required in any package.
"""
import argparse,hashlib,importlib.util,json,mmap,re,shutil,tempfile,zipfile
from pathlib import Path
RECEIPT="assets/farm-import-attestation/receipt.json"
RECEIPT_SHA="5f03c205cfb42d45395de6a1e5035538eb8078a938a53f7c9511bf4a36101675"
def sha(b):return hashlib.sha256(b).hexdigest()
def fsha(p):
 with p.open("rb") as f:return hashlib.file_digest(f,"sha256").hexdigest()
def one_path(text):
 a=re.findall(r'^path="res://([^"]+)"$',text,re.M)
 assert len(a)==1 and not re.search(r'^path\.[^=]+=',text,re.M),a
 assert re.fullmatch(r'\.godot/imported/[^/]+\.glb-[a-f0-9]{32}\.scn',a[0]),a
 return a[0]
def stage_receipt(stage):
 rp=stage/RECEIPT;assert fsha(rp)==RECEIPT_SHA
 source=json.loads(rp.read_text())
 assert len(source)==5
 expected={"assets/rice-source/rice-"+i+"-near.glb" for i in ("seedling","tillering","heading","maturity")}|{"assets/machinery/combine-harvester-lod0.glb"}
 assert {k.removeprefix("res://") for k in source}==expected
 rows={}
 for k,record in source.items():
  path=k.removeprefix("res://")
  if path=="assets/machinery/combine-harvester-lod0.glb":
   assert not (stage/path).exists() and not (stage/(path+".import")).exists()
   continue # separately exact-attested canonical scene, receipts and textures
  assert fsha(stage/path)==record["raw_sha"]
  imp=(stage/(path+".import")).read_text()
  assert re.search(r'^importer="scene"$',imp,re.M) and re.search(r'^type="PackedScene"$',imp,re.M)
  remap=one_path(imp);data=stage/remap
  assert data.is_file() and data.stat().st_size>0
  rows[path]={"payload":remap,"payload_sha":fsha(data),"payload_bytes":data.stat().st_size,"source_sha":record["raw_sha"],"fingerprint":record["fingerprint"]}
 assert len(rows)==4
 return rows
def check(index,read,rows):
 assert RECEIPT in index and sha(read(RECEIPT))==RECEIPT_SHA,"Farm import receipt missing or changed"
 out={}
 for raw,r in rows.items():
  assert raw not in index,("Raw GLB shipped unexpectedly",raw)
  imp=raw+".import";payload=r["payload"]
  assert imp in index and payload in index,("Missing farm scene remap/payload",imp,payload)
  assert one_path(read(imp).decode())==payload
  b=read(payload);assert len(b)==r["payload_bytes"] and sha(b)==r["payload_sha"],payload
  out[raw]={"remap":imp,"payload":payload,"payload_bytes":len(b),"payload_sha":sha(b),"exact_stage_payload":True,"raw_source_absent":True}
 return {"receipt_sha":RECEIPT_SHA,"sources":out,"raw_glb_duplication":False}
def parser():
 path=Path(__file__).with_name("a131-package-texture-attestation.py")
 spec=importlib.util.spec_from_file_location("a131_texture_attestation",path)
 m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m);return m
def verify_pck(path,rows):
 with path.open("rb") as f,mmap.mmap(f.fileno(),0,access=mmap.ACCESS_READ) as data:
  ix=parser().pck_index(data)
  def read(n):
   lo,size,flags=ix[n];assert flags==0,(n,flags)
   return data[lo:lo+size]
  return check(ix,read,rows)
def verify_apk(path,rows):
 with zipfile.ZipFile(path) as z:
  ix={}
  for x in z.infolist():
   if not x.filename.startswith("assets/"):continue
   n=x.filename.removeprefix("assets/");assert n not in ix;ix[n]=x
  if RECEIPT in ix:return check(ix,lambda n:z.read(ix[n]),rows)
  hits=[]
  for x in z.infolist():
   if not x.filename.endswith(".pck"):continue
   with tempfile.TemporaryDirectory() as t:
    p=Path(t)/"embedded.pck"
    with z.open(x) as src,p.open("wb") as dst:shutil.copyfileobj(src,dst)
    try:q=verify_pck(p,rows)
    except (AssertionError,ValueError):continue
    hits.append(dict(q,apk_pack=x.filename))
  assert len(hits)==1,"No unique APK pack contains exact farm scene receipt and remaps"
  return hits[0]
def main():
 p=argparse.ArgumentParser()
 for k in ("stage","windows","android","output"):p.add_argument("--"+k,type=Path,required=k in ("stage","output"))
 a=p.parse_args();assert a.windows or a.android
 rows=stage_receipt(a.stage);out={"source_stage":rows,"actual_export_runtime_executed":False}
 for k,v in (("windows",a.windows),("android",a.android)):
  if v:out[k]=verify_apk(v,rows) if k=="android" else verify_pck(v,rows);out[k]["package_sha256"]=fsha(v)
 a.output.write_text(json.dumps(out,indent=2)+"\n")
 print("A136_FARM_EXPORTED_PAYLOAD_ATTESTATION_PASS",len(rows))
if __name__=="__main__":main()
