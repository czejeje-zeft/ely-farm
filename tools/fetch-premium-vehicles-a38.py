"""Authorized public CC-BY source meshes: individual downloads and original provenance."""
from pathlib import Path
import requests,re,base64,json,hashlib,struct
root=Path(__file__).resolve().parents[1];out=root/'assets/source-premium-vehicles-a38';out.mkdir(exist_ok=True)
pages={
 'premium-vehicles':['flagship-luxury-saloon','luxury-suv','desert-performance-pickup'],
 'premium-motorcycles':['race-sport-bike','jump-dirt-bike','grand-touring-bike','city-scooter']
}
models={}
for cat,wanted in pages.items():
 page='https://vinish.dev/free-3d-models/'+cat;r=requests.get(page,timeout=25);r.raise_for_status()
 assert 'creativecommons.org/licenses/by/4.0' in r.text or 'CC BY 4.0' in r.text
 for encoded in re.findall(r'data:text/javascript;base64,([A-Za-z0-9+/=]+)',r.text):
  try:q=base64.b64decode(encoded).decode('utf8')
  except:continue
  i=q.find('{"models":[')
  if i<0:continue
  data,_=json.JSONDecoder().raw_decode(q[i:])
  for item in data['models']:
   slug=item['key'].split('/')[-1]
   if slug in wanted:models[slug]=(page,item)
 print('SOURCE_PAGE_MODELS',cat,[x for x in wanted if x in models],flush=True)
assert len(models)==7, list(models)
manifest={'status':'specimens pending actual native visual review; not integrated','license':'CC BY 4.0','creator':'vinish.dev','license_url':'https://creativecommons.org/licenses/by/4.0/','entries':[]}
for slug,(page,item) in models.items():
 url=item['url'];assert url.startswith('https://vinish-characters.pages.dev/') or url.startswith('https://models.vinish.dev/')
 r=requests.get(url,timeout=90);r.raise_for_status();b=r.content
 assert b[:4]==b'glTF' and struct.unpack_from('<I',b,8)[0]==len(b)
 n,t=struct.unpack_from('<II',b,12);assert t==0x4e4f534a;j=json.loads(b[20:20+n])
 names=[x.get('name','') for x in j.get('nodes',[])]
 assert len(j.get('scenes',[]))>=3 and any('Wheel' in x for x in names),'not advertised game-ready source'
 tri=sum(j['accessors'][q.get('indices',q['attributes']['POSITION'])]['count']//3 for m in j['meshes'] for q in m['primitives'] if q.get('mode',4)==4)
 filename=slug+'.glb';(out/filename).write_bytes(b)
 manifest['entries'].append({'file':filename,'source_page':page,'source_url':url,'license':'CC BY 4.0','credit':f'{item.get("title",slug)} by vinish.dev ({page}), CC BY 4.0','asset_copyright':j['asset'].get('copyright',''),'sha256':hashlib.sha256(b).hexdigest(),'bytes':len(b),'triangles_all_scenes':tri,'scenes':[v.get('name','') for v in j['scenes']],'nodes':len(names),'wheel_nodes':[x for x in names if 'Wheel' in x and 'LOD' not in x and 'Collider' not in x][:25],'door_nodes':[x for x in names if 'Door' in x and 'LOD' not in x][:25],'animations':[a.get('name','') for a in j.get('animations',[])]})
 print('PREMIUM_SOURCE',slug,len(b),tri,'scenes',len(j['scenes']),'node',len(names),flush=True)
 (out/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n',encoding='utf8')
