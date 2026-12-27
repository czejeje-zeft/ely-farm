from pathlib import Path
import requests,hashlib,json,zipfile,io
R=Path(__file__).resolve().parents[1];O=R/'assets/source-pasture-a22';O.mkdir(exist_ok=True);C=Path.home()/'ely-farm-tools/pasture-a22';C.mkdir(exist_ok=True)
S=requests.Session();S.headers['User-Agent']='Ely Farm native visual qualification czejeje-zeft/ely-farm';m={'files':[],'sources':[]}
def fetch(meta,path):
 assert meta['url'].startswith('https://dl.polyhaven.org/file/ph-assets/');path.parent.mkdir(parents=True,exist_ok=True)
 if not path.exists() or hashlib.md5(path.read_bytes()).hexdigest()!=meta['md5']:
  r=S.get(meta['url'],timeout=45);r.raise_for_status();assert len(r.content)==meta['size'] and hashlib.md5(r.content).hexdigest()==meta['md5'];path.write_bytes(r.content)
 return hashlib.sha256(path.read_bytes()).hexdigest()
for key in ['grass_ground','grass_path_2']:
 try:
  f=S.get('https://api.polyhaven.com/files/'+key,timeout=25);f.raise_for_status();d=f.json()
  for k in ['Diffuse','nor_gl','Rough','AO','Displacement']:
   if k not in d:continue
   meta=d[k]['1k']['jpg'];p=O/(key+'-'+k.lower()+'.jpg');sha=fetch(meta,p)
   m['files'].append({'file':p.name,'source':'https://polyhaven.com/a/'+key,'license':'CC0','sha256':sha,'source_md5':meta['md5'],'source_url':meta['url'],'source_bytes':meta['size']})
  print('GROUND VERIFIED',key,flush=True)
 except Exception as e:print('GROUND FAILED',key,str(e),flush=True)
for key in ['Grass001','Grass004']:
 try:
  url='https://ambientcg.com/get?file='+key+'_1K-JPG.zip';p=C/(key+'.zip')
  if not p.exists():
   r=S.get(url,timeout=75);r.raise_for_status();assert r.content[:2]==b'PK';p.write_bytes(r.content)
  b=p.read_bytes();z=zipfile.ZipFile(io.BytesIO(b));names=z.namelist()
  for k in ['Color','NormalGL','Roughness','Displacement','AmbientOcclusion']:
   name=next((n for n in names if n.endswith('_'+k+'.jpg')),None)
   if not name:continue
   out=O/(key+'-'+k.lower()+'.jpg');out.write_bytes(z.read(name));m['files'].append({'file':out.name,'source':'https://ambientcg.com/view?id='+key,'license':'CC0','sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'archive_sha256':hashlib.sha256(b).hexdigest(),'source_url':url,'source_file':name})
  print('AMBIENTCG VERIFIED',key,flush=True)
 except Exception as e:print('AMBIENTCG FAILED',key,str(e),flush=True)
key='grass_medium_02'
try:
 d=S.get('https://api.polyhaven.com/files/'+key,timeout=25);d.raise_for_status();g=d.json()['gltf']['1k']['gltf'];folder=C/key;fn=key+'_1k.gltf';fetch(g,folder/fn)
 rec={'model':key,'license':'CC0','page':'https://polyhaven.com/a/'+key,'files':[{**g,'file':fn}]}
 for name,dep in g.get('include',{}).items():
  fetch(dep,folder/name);rec['files'].append({**dep,'file':name})
 m['sources'].append(rec);print('GRASS MODEL VERIFIED',key,flush=True)
except Exception as e:print('GRASS MODEL FAILED',str(e),flush=True)
(O/'manifest.json').write_text(json.dumps(m,indent=2)+'\n',encoding='utf-8')
