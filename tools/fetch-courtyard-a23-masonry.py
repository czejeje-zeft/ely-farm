from pathlib import Path
import requests,hashlib,json
out=Path('assets/source-courtyard-a23');p=out/'manifest.json';m=json.loads(p.read_text());key='japanese_stone_wall'
s=requests.Session();s.headers['User-Agent']='Ely Farm CC0 architectural stone relief'
data=s.get('https://api.polyhaven.com/files/'+key,timeout=20).json();records=[]
for kind in ['diff','nor_gl','rough','disp','ao']:
 aliases={'diff':['diffuse'],'nor_gl':['nor_gl'],'rough':['rough'],'disp':['displacement'],'ao':['ao']}
 k=next((a for a in data if a.lower() in aliases[kind]),None)
 if k is None:print('MISSING',kind);continue
 d=data[k]['2k'].get('jpg') or data[k]['2k'].get('png');r=s.get(d['url'],timeout=30);r.raise_for_status();assert hashlib.md5(r.content).hexdigest()==d['md5'] and len(r.content)==d['size']
 name='masonry-'+kind+'.'+d['url'].split('.')[-1];f=out/name;f.write_bytes(r.content);rec={'file':name,'url':d['url'],'md5':d['md5'],'sha256':hashlib.sha256(r.content).hexdigest(),'bytes':len(r.content),'license':'CC0','source':'https://polyhaven.com/a/'+key,'normal_map':kind=='nor_gl'};records.append(rec);print(name,len(r.content),flush=True)
m['files']=[v for v in m['files'] if not v['file'].startswith('masonry-')]+records
m['masonry_source']={'asset':key,'page':'https://polyhaven.com/a/'+key,'files':records}
p.write_text(json.dumps(m,indent=2)+'\n')
