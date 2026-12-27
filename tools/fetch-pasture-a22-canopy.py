from pathlib import Path
import requests,hashlib,json
O=Path('assets/source-pasture-a22');C=Path.home()/'ely-farm-tools/pasture-a22';m=json.loads((O/'manifest.json').read_text(encoding='utf-8'));S=requests.Session();S.headers['User-Agent']='Ely Farm CC0 shade tree qualification'
for key in ['jacaranda_tree','fern_02','shrub_04']:
 try:
  r=S.get('https://api.polyhaven.com/files/'+key,timeout=30);r.raise_for_status();d=r.json()['gltf']['1k']['gltf'];folder=C/key;folder.mkdir(exist_ok=True);records=[]
  for file,meta in [(key+'_1k.gltf',d)]+list(d.get('include',{}).items()):
   p=folder/file;p.parent.mkdir(parents=True,exist_ok=True)
   if not p.exists() or hashlib.md5(p.read_bytes()).hexdigest()!=meta['md5']:
    rr=S.get(meta['url'],timeout=75);rr.raise_for_status();assert len(rr.content)==meta['size'] and hashlib.md5(rr.content).hexdigest()==meta['md5'];p.write_bytes(rr.content)
   records.append({'file':file,'url':meta['url'],'md5':meta['md5'],'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'bytes':p.stat().st_size})
  g=json.loads((folder/(key+'_1k.gltf')).read_text());print(key,len(g['meshes']),sum(g['accessors'][p['indices']]['count']//3 for m in g['meshes'] for p in m['primitives'] if 'indices'in p),flush=True);m['sources'].append({'model':key,'page':'https://polyhaven.com/a/'+key,'license':'CC0','files':records})
 except Exception as e:print('FAILED',key,str(e),flush=True)
 (O/'manifest.json').write_text(json.dumps(m,indent=2)+'\n',encoding='utf-8')
