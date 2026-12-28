from pathlib import Path
import requests,json,hashlib,concurrent.futures
root=Path(__file__).resolve().parents[1];dest=root/'assets/source-ground-a58';dest.mkdir(exist_ok=True)
slugs=['gravel_road','grass_path_3'];maps={'Diffuse':'diffuse.jpg','nor_gl':'normal.jpg','Rough':'roughness.jpg','Displacement':'displacement.jpg','AO':'ao.jpg'}
for slug in slugs:
 api=requests.get('https://api.polyhaven.com/files/'+slug,timeout=30);api.raise_for_status();data=api.json();folder=dest/slug;folder.mkdir(exist_ok=True)
 def fetch(item):
  key,name=item;info=data[key]['2k']['jpg'];r=requests.get(info['url'],timeout=75);r.raise_for_status();raw=r.content;assert len(raw)==info['size'];assert hashlib.md5(raw).hexdigest()==info['md5'];(folder/name).write_bytes(raw);return {'type':key,'file':name,'url':info['url'],'md5':info['md5'],'sha256':hashlib.sha256(raw).hexdigest(),'bytes':len(raw)}
 with concurrent.futures.ThreadPoolExecutor(max_workers=4) as e: rows=list(e.map(fetch,maps.items()))
 (folder/'manifest.json').write_text(json.dumps({'source':'https://polyhaven.com/a/'+slug,'license':'CC0','resolution':'2K','maps':rows},indent=2)+'\n');print(slug,sum(x['bytes'] for x in rows),flush=True)
