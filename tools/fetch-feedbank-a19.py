from pathlib import Path
import requests,json,hashlib,urllib.parse
from PIL import Image
R=Path(__file__).resolve().parents[1];out=R/'assets/source-feedbank-a19';out.mkdir(exist_ok=True);cache=R/'assets/foliage-cache/feedbank-a19';cache.mkdir(parents=True,exist_ok=True);s=requests.Session();s.headers['User-Agent']='ElyFarm native feed storage CC0 material development';files=[]
for name in ['hessian_230','reed_roof_03']:
 d=s.get('https://api.polyhaven.com/files/'+name,timeout=25);d.raise_for_status();d=d.json();info=s.get('https://api.polyhaven.com/info/'+name,timeout=25).json()
 for k in ['Diffuse','nor_gl','Rough','AO']:
  if k not in d:continue
  meta=d[k]['1k']['jpg'];assert meta['url'].startswith('https://dl.polyhaven.org/file/ph-assets/');p=out/(name+'-'+k.lower()+'.jpg')
  if not p.exists() or hashlib.md5(p.read_bytes()).hexdigest()!=meta['md5']:
   r=s.get(meta['url'],timeout=40);r.raise_for_status();assert len(r.content)==meta['size'] and hashlib.md5(r.content).hexdigest()==meta['md5'];p.write_bytes(r.content)
  files.append({'asset':'feed-material','file':p.name,'license':'CC0','page':'https://polyhaven.com/a/'+name,'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'authors':info.get('authors'),'dimensions_mm':info.get('dimensions')});print('FEED_PBR',p.name,flush=True)
(out/'manifest.json').write_text(json.dumps({'files':files,'photos':[]},indent=2)+'\n',encoding='utf-8')
photos=[]
for name,local,page,author,license in [('Hay12 (38828857032).jpg','hay-close.jpg','https://commons.wikimedia.org/wiki/File:Hay12_(38828857032).jpg','NRCS Montana / USDA','US public domain'),('Two straw bales.jpg','straw-bales.jpg','https://commons.wikimedia.org/wiki/File:Two_straw_bales.jpg','Pixabay uploader per Commons source','CC0 1.0')]:
 f=name.replace(' ','_');h=hashlib.md5(f.encode()).hexdigest();url=f'https://upload.wikimedia.org/wikipedia/commons/{h[0]}/{h[:2]}/{urllib.parse.quote(f)}';p=cache/local
 if not p.exists():
  r=s.get(url,timeout=40)
  if r.status_code==429:print("PHOTO_RATE_LIMIT_DEFERRED",local);break
  r.raise_for_status();p.write_bytes(r.content)
 im=Image.open(p);p0=im.copy();p0.thumbnail((1000,800));p0.save(cache/('preview-'+local));photos.append({'source_file':local,'page':page,'source_url':url,'author':author,'license':license,'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'dimensions':im.size});print('FEED_PHOTO',local,im.size,flush=True)
(out/'manifest.json').write_text(json.dumps({'files':files,'photos':photos},indent=2)+'\n',encoding='utf-8')
