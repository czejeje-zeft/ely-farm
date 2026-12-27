import requests,json,hashlib
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1];OUT=ROOT/'assets/source-crop-a16';S=requests.Session();S.headers['User-Agent']='ElyFarm native greenhouse PBR';mp=OUT/'manifest.json';manifest=json.loads(mp.read_text(encoding='utf-8'));manifest['files']=[x for x in manifest['files'] if x['asset']!='greenhouse-surface'];
for name in ['concrete_floor','gravel_ground_01']:
 d=S.get('https://api.polyhaven.com/files/'+name,timeout=30);d.raise_for_status();d=d.json();inf=S.get('https://api.polyhaven.com/info/'+name,timeout=30).json()
 for k in ['Diffuse','nor_gl','Rough','AO']:
  if k not in d:continue
  a=d[k]['1k']['jpg'];assert a['url'].startswith('https://dl.polyhaven.org/file/ph-assets/');p=OUT/(name+'-'+k.lower()+'.jpg')
  if not p.exists() or hashlib.md5(p.read_bytes()).hexdigest()!=a['md5']:
   r=S.get(a['url'],timeout=40);r.raise_for_status();assert len(r.content)==a['size'] and hashlib.md5(r.content).hexdigest()==a['md5'];p.write_bytes(r.content)
  manifest['files'].append({'asset':'greenhouse-surface','file':p.name,'page':'https://polyhaven.com/a/'+name,'license':'CC0','authors':inf.get('authors'),'dimensions_mm':inf.get('dimensions'),'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'md5':a['md5']});print('GREENHOUSE_PBR',p.name,flush=True)
from PIL import Image,ImageEnhance
p=OUT/'concrete-neutral.jpg';ImageEnhance.Color(Image.open(OUT/'concrete_floor-diffuse.jpg').convert('RGB')).enhance(.13).save(p,quality=94)
manifest['files']=[r for r in manifest['files'] if r['file']!=p.name];manifest['files'].append({'asset':'greenhouse-surface','file':p.name,'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'source':'concrete_floor-diffuse.jpg','derivative':'desaturation to neutral grey; source CC0'})
mp.write_text(json.dumps(manifest,indent=2)+'\n',encoding='utf-8')
