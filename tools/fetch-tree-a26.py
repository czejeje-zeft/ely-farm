from pathlib import Path
import requests,hashlib,json
cache=Path.home()/'ely-farm-tools/tree-a26'
out=Path('assets/source-tree-a26');cache.mkdir(exist_ok=True);out.mkdir(exist_ok=True)
s=requests.Session();s.headers['User-Agent']='Ely Farm CC0 dense canopy visual qualification'
sources=[]
for key in ['island_tree_01','island_tree_02']:
 folder=cache/key;folder.mkdir(exist_ok=True)
 r=s.get('https://api.polyhaven.com/files/'+key,timeout=30);r.raise_for_status();data=r.json();d=data['gltf']['2k']['gltf'];records=[]
 leading=[(key+'_2k.gltf',d)]+list(d.get('include',{}).items())
 for name,meta in leading:
  p=folder/name;p.parent.mkdir(parents=True,exist_ok=True)
  if not p.exists() or hashlib.md5(p.read_bytes()).hexdigest()!=meta['md5']:
   rr=s.get(meta['url'],timeout=100);rr.raise_for_status();assert len(rr.content)==meta['size'] and hashlib.md5(rr.content).hexdigest()==meta['md5'];p.write_bytes(rr.content)
  records.append({'file':name,'url':meta['url'],'md5':meta['md5'],'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'bytes':p.stat().st_size})
 j=json.loads((folder/(key+'_2k.gltf')).read_text());print(key,'nodes',[(n.get('name'),n.get('mesh')) for n in j['nodes']],flush=True)
 print(key,'materials',[(m.get('name'),m.get('alphaMode')) for m in j['materials']],flush=True)
 print(key,'images',[i.get('uri') for i in j['images']],flush=True)
 print(key,'alpha-map-keys',[k for k in data if 'alpha' in k.lower()],flush=True)
 print(key,'tris',[(m.get('name'),sum(j['accessors'][p['indices']]['count']//3 for p in m['primitives'] if 'indices' in p)) for m in j['meshes']],flush=True)
 for name in [k for k in data if 'alpha' in k.lower()]:
  meta=data[name]['2k'].get('png') or data[name]['2k'].get('jpg')
  if not meta:continue
  file=folder/(name+'-official.'+meta['url'].split('.')[-1]);rr=s.get(meta['url'],timeout=50);rr.raise_for_status();assert hashlib.md5(rr.content).hexdigest()==meta['md5'] and len(rr.content)==meta['size'];file.write_bytes(rr.content)
  records.append({'file':file.name,'url':meta['url'],'md5':meta['md5'],'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'bytes':file.stat().st_size})
 sources.append({'asset':key,'page':'https://polyhaven.com/a/'+key,'license':'CC0','files':records,'semantic':'Generic dense coastal canopy source; no botanical species assertion.'})
 (out/'source-manifest.json').write_text(json.dumps(sources,indent=2)+'\n',encoding='utf-8')
