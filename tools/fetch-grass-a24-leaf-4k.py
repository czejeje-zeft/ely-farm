from pathlib import Path
from PIL import Image
from scipy.ndimage import label,find_objects
import requests,hashlib,json,numpy as np
out=Path('assets/source-grass-a24');cache=Path.home()/'ely-farm-tools/grass-a24';cache.mkdir(exist_ok=True);src='grass_bermuda_01'
d=requests.get('https://api.polyhaven.com/files/'+src,timeout=20).json();records=[]
for k,ext in [('Diffuse','jpg'),('Alpha','png'),('nor_gl','jpg')]:
 v=d[k]['4k'][ext];p=cache/(k+'.'+ext)
 if not p.exists() or hashlib.md5(p.read_bytes()).hexdigest()!=v['md5']:
  r=requests.get(v['url'],timeout=40);r.raise_for_status();assert hashlib.md5(r.content).hexdigest()==v['md5'] and len(r.content)==v['size'];p.write_bytes(r.content)
 records.append({'file':p.name,'url':v['url'],'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'md5':v['md5'],'bytes':p.stat().st_size});print(p.name,p.stat().st_size,flush=True)
rgb=np.array(Image.open(cache/'Diffuse.jpg').convert('RGB'));alpha=np.array(Image.open(cache/'Alpha.png').convert('L'));normal=np.array(Image.open(cache/'nor_gl.jpg').convert('RGB'))
assert rgb.shape[:2]==alpha.shape==normal.shape[:2]
files=[]
for k,rect in [(9,[945,598,957,1011]),(10,[971,598,983,1011])]:
 x0,y0,x1,y1=rect;sx=rgb.shape[1]/1024;sy=rgb.shape[0]/1024;x0,x1=int(x0*sx)-3,int(x1*sx)+3;y0,y1=int(y0*sy),int(y1*sy)
 c=rgb[y0:y1,x0:x1];n=normal[y0:y1,x0:x1];a=alpha[y0:y1,x0:x1]
 for tag,data in [('color',c),('normal',n)]:
  rows=[]
  for row in range(data.shape[0]):
   v=np.flatnonzero((a[row]>245)&(c[row].max(axis=1)>25))
   if len(v)<2:v=np.flatnonzero((a[row]>210)&(c[row].max(axis=1)>25))
   if len(v)<2:
    rows.append(rows[-1] if rows else np.array([[76,82,38]]*32,dtype=np.uint8) if tag=='color' else np.array([[128,128,255]]*32,dtype=np.uint8));continue
   coords=np.linspace(np.quantile(v,.15),np.quantile(v,.85),32);row_data=np.stack([np.interp(coords,np.arange(data.shape[1]),data[row,:,channel]) for channel in range(3)],axis=1);rows.append(np.uint8(np.clip(row_data,0,255)))
  f=out/f'bermuda-leaf-{k}-{tag}.png';Image.fromarray(np.array(rows)).resize((32,512),Image.Resampling.LANCZOS).save(f,optimize=True)
  files.append({'file':f.name,'sha256':hashlib.sha256(f.read_bytes()).hexdigest(),'source_asset':'grass_bermuda_01 4K CC0 original','source_rectangle_px':[x0,y0,x1,y1],'source_component':k,'normal_map':tag=='normal','license':'CC0'})
m={'files':files,'source':'https://polyhaven.com/a/'+src,'sources':records,'source_resolution':list(rgb.shape[:2]),'derivative':'4K official source strips core opaque pixels per row, source albedo and normal resampled to 32x512; separate actual physical curved blade geometry with no alpha.'}
(out/'manifest.json').write_text(json.dumps(m,indent=2)+'\n')
