from pathlib import Path
import requests,hashlib,json
out=Path('assets/source-courtyard-a23');out.mkdir(exist_ok=True);cache=Path.home()/'ely-farm-tools/courtyard-a23';cache.mkdir(exist_ok=True)
s=requests.Session();s.headers['User-Agent']='Ely Farm CC0 courtyard scanned stone review'
sources=[]
for key in ['stone_01','rock_07','rock_09','rock_moss_set_01','boulder_01','flower_gazania']:
 folder=cache/key;folder.mkdir(exist_ok=True)
 d=s.get('https://api.polyhaven.com/files/'+key,timeout=25).json()['gltf']['1k']['gltf'];files=[]
 for name,meta in [(key+'_1k.gltf',d)]+list(d.get('include',{}).items()):
  path=folder/name;path.parent.mkdir(parents=True,exist_ok=True)
  if not path.exists() or hashlib.md5(path.read_bytes()).hexdigest()!=meta['md5']:
   r=s.get(meta['url'],timeout=60);r.raise_for_status();assert hashlib.md5(r.content).hexdigest()==meta['md5'] and len(r.content)==meta['size'];path.write_bytes(r.content)
  files.append({'file':name,'url':meta['url'],'md5':meta['md5'],'sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'bytes':path.stat().st_size})
 j=json.loads((folder/(key+'_1k.gltf')).read_text());print(key,[(n.get('name'),n.get('mesh')) for n in j['nodes']],flush=True);sources.append({'asset':key,'license':'CC0','page':'https://polyhaven.com/a/'+key,'files':files})
(out/'source-manifest.json').write_text(json.dumps(sources,indent=2)+'\n')
catalog=s.get('https://api.polyhaven.com/assets?t=models',timeout=20).json();print('FLOWER',[(k,v.get('name')) for k,v in catalog.items() if any(x in k for x in ['flower','hibiscus','rose','orchid','daisy','lily','lavender'])])
