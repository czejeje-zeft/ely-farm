"""Fetch explicit public pinned CC0 models; inspect GLB header and source metadata."""
from pathlib import Path
import requests,hashlib,json,struct,time
from concurrent.futures import ThreadPoolExecutor
root=Path(__file__).resolve().parents[1]
out=root/"assets/source-crop-a44";out.mkdir(exist_ok=True)
slugs=["corn-row","young-corn-row","dry-corn-row","meadow-grass-patch","grass-clump","young-pumpkin-vine","common-reed"]
def get(req):
 slug,lod=req;url=f"https://tevy.dev/models/{slug}/v1/lod{lod}.glb";f=out/f"{slug}-lod{lod}.glb"
 if f.exists():b=f.read_bytes()
 else:
  r=requests.get(url,headers={"User-Agent":"ELYFarmAssetStudy/1.0"},timeout=40);r.raise_for_status();b=r.content
 assert b[:4]==b"glTF" and len(b)==struct.unpack_from("<I",b,8)[0],url
 ln,kind=struct.unpack_from("<II",b,12);assert kind==0x4e4f534a;d=json.loads(b[20:20+ln])
 triangles=sum(d["accessors"][p["indices"]]["count"]//3 for mesh in d["meshes"] for p in mesh["primitives"] if "indices" in p and p.get("mode",4)==4)
 assert triangles>50 and len(b)>1024
 f.write_bytes(b)
 return {"file":f.name,"source":url,"model":slug,"lod":lod,"bytes":len(b),"sha256":hashlib.sha256(b).hexdigest(),"triangles":triangles,"license":"CC0 1.0","asset_metadata":d["asset"]}
# Bounded sequential requests in deference to public host; do not retry refusals.
entries=[]
for slug in slugs:
 for lod in [0,1,2]:
  entry=get((slug,lod));entries.append(entry);print(entry["file"],entry["triangles"],flush=True);time.sleep(.35)
(out/"manifest.json").write_text(json.dumps({"provider":"tevy.dev","license_page":"https://tevy.dev/docs","entries":entries},indent=2)+"\n")
