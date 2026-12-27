from pathlib import Path
import requests,json,hashlib
R=Path(__file__).resolve().parents[1];out=R/'assets/source-workshop-a17/vehicles';out.mkdir(parents=True,exist_ok=True);cache=R/'assets/foliage-cache/workshop-a17/vehicles';cache.mkdir(parents=True,exist_ok=True)
S=requests.Session();S.headers['User-Agent']='ElyFarm native vehicle development';records=[]
for name in ['farm-tractor','forklift','grain-trailer']:
 for lod in [0,1,2]:
  url=f'https://tevy.dev/models/{name}/v1/lod{lod}.glb';f=cache/f'{name}-lod{lod}.glb'
  if not f.exists():
   r=S.get(url,timeout=50);r.raise_for_status();assert r.content[:4]==b'glTF';f.write_bytes(r.content)
  records.append({'asset':name,'file':f.name,'source_url':url,'page':'https://tevy.dev/models/'+name,'license':'CC0 1.0','source_sha256':hashlib.sha256(f.read_bytes()).hexdigest()});print('VEHICLE_SOURCE',f.name,f.stat().st_size,flush=True)
(out/'source-manifest.json').write_text(json.dumps({'files':records},indent=2)+'\n',encoding='utf-8')
