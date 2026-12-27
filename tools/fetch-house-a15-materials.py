import requests,json,hashlib
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1];OUT=ROOT/'assets/source-house-a15/materials';OUT.mkdir(parents=True,exist_ok=True)
S=requests.Session();S.headers['User-Agent']='Ely Farm PBR architecture'
def get(u):
 r=S.get(u,timeout=50);r.raise_for_status();return r.content
manifest=json.loads((OUT/'manifest.json').read_text()) if (OUT/'manifest.json').exists() else {}
for name in ['white_plaster_02','wood_floor','large_grey_tiles','marble_01','rough_linen']:
 d=json.loads(get('https://api.polyhaven.com/files/'+name));info=json.loads(get('https://api.polyhaven.com/info/'+name))
 target=OUT/name;target.mkdir(exist_ok=True);maps={}
 for k in ['Diffuse','nor_gl','Rough','AO']:
  if k not in d:continue
  meta=d[k]['1k']['jpg'];assert meta['url'].startswith('https://dl.polyhaven.org/file/ph-assets/')
  p=target/(k.lower()+'.jpg')
  if not p.exists() or hashlib.md5(p.read_bytes()).hexdigest()!=meta['md5']:
   b=get(meta['url']);assert len(b)==meta['size'] and hashlib.md5(b).hexdigest()==meta['md5'];p.write_bytes(b)
  maps[k]={'file':p.name,'md5':meta['md5'],'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'bytes':meta['size']}
 if 'clean_derivative' in manifest.get(name,{}).get('maps',{}):maps['clean_derivative']=manifest[name]['maps']['clean_derivative']
 manifest[name]={'source':'https://polyhaven.com/a/'+name,'license':'CC0','authors':info.get('authors'),'dimensions':info.get('dimensions'),'maps':maps}
 print('HOUSE_SURFACE',name,info.get('dimensions'),flush=True)
(OUT/'manifest.json').write_text(json.dumps(manifest,indent=2))
