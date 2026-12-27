import requests,json,hashlib
from pathlib import Path
R=Path(__file__).resolve().parents[1];out=R/'assets/source-workshop-a17/materials';out.mkdir(parents=True,exist_ok=True);s=requests.Session();s.headers['User-Agent']='ElyFarm workshop photo surface';files=[]
for name in ['corrugated_iron']:
 d=s.get('https://api.polyhaven.com/files/'+name,timeout=30);d.raise_for_status();d=d.json();info=s.get('https://api.polyhaven.com/info/'+name,timeout=30).json()
 for k in ['Diffuse','nor_gl','Rough','AO','Metal','Displacement']:
  if k not in d:continue
  a=d[k]['1k']['jpg'];assert a['url'].startswith('https://dl.polyhaven.org/file/ph-assets/');p=out/(name+'-'+k.lower()+'.jpg')
  if not p.exists() or hashlib.md5(p.read_bytes()).hexdigest()!=a['md5']:
   r=s.get(a['url'],timeout=45);r.raise_for_status();assert len(r.content)==a['size'] and hashlib.md5(r.content).hexdigest()==a['md5'];p.write_bytes(r.content)
  files.append({'asset':name,'file':p.name,'page':'https://polyhaven.com/a/'+name,'license':'CC0','authors':info.get('authors'),'dimensions_mm':info.get('dimensions'),'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'source_md5':a['md5']});print('WORKSHOP_SURFACE',p.name,flush=True)
(out/'manifest.json').write_text(json.dumps({'files':files},indent=2)+'\n',encoding='utf-8')
