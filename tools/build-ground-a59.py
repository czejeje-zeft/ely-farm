from pathlib import Path
import re,json,hashlib
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
root=Path(__file__).resolve().parents[1];out=root/'assets/source-ground-a59';out.mkdir(exist_ok=True);native=root/'native/assets/generated';W=2048;H=2081
# Exact private courtyard mesh dimensions and actual plan bed/pond constants.
minx,minz=-17.5,-17.;size_x,size_z=31.,31.5
x=(np.arange(W,dtype=np.float32)+.5)/W*size_x+minx;z=(np.arange(H,dtype=np.float32)+.5)/H*size_z+minz;X,Z=np.meshgrid(x,z);PX=X+7.5;PZ=Z+9

def smooth(a,b,x):
 t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def read_vectors(file,key):
 s=(root/'native'/file).read_text(encoding='utf8');m=re.search(r'const '+key+r'[^=]*=\[(.*?)\]',s,re.S);assert m,key;return [[float(v) for v in p.split(',')] for p in re.findall(r'Vector4\(([^)]*)\)',m.group(1))]
beds=read_vectors('courtyard_a23_lab.gd','BEDS')+read_vectors('tree_a26_courtyard_lab.gd','NEW_BEDS');pools=read_vectors('estate_homestead_a30.gd','POOLS');print('A59 source beds',len(beds),'pools',len(pools),flush=True)
macro=.5+.23*np.sin(X*.62+np.sin(Z*.31)*1.5)+.16*np.sin(Z*.67-X*.23)+.09*np.sin(X*2.9+Z);macro=np.clip(macro,0,1)
edge=.09*np.sin(PX*5.2+PZ*9.4)+.045*np.sin(PX*14.7-PZ*7.3)
bed=np.zeros((H,W),np.float32);pool=bed.copy()
for a,b,rx,rz in beds:
 q=np.sqrt(((PX-a)/rx)**2+((PZ-b)/rz)**2);bed=np.maximum(bed,1-smooth(.68,1.25,q+edge))
for a,b,rx,rz in pools:
 q=np.sqrt(((PX-a)/rx)**2+((PZ-b)/rz)**2);pool=np.maximum(pool,1-smooth(.8,1.24,q+edge))
pathx=3.35+.70*np.sin(np.maximum(0.,PZ-13.)*.27);path=(1-smooth(.61,1.19,np.abs(PX-pathx)+edge*.6))*smooth(11,12,PZ)*(1-smooth(24.5,25.2,PZ));dirt=np.clip(np.maximum(bed*.86,pool*.91)+smooth(.66,.96,macro)*.16*(1-bed),0,1)
# Each photographed material repeats at its published meter scale. No directional shadows painted into albedo.
sources={'lawn':('pasture-a22/Grass001-',{'c':'color.jpg','n':'normalgl.jpg','r':'roughness.jpg','h':'displacement.jpg','a':'ambientocclusion.jpg'},.95),'lawn2':('pasture-a22/Grass004-',{'c':'color.jpg','n':'normalgl.jpg','r':'roughness.jpg','h':'displacement.jpg','a':'ambientocclusion.jpg'},.62),'moss':('courtyard-ground/Ground037/',{'c':'diffuse.jpg','n':'nor_gl.jpg','r':'rough.jpg','h':'displacement.jpg'},.82),'soil':('terrain-scans/mud_forest/',{'c':'diffuse.jpg','n':'nor_gl.jpg','r':'rough.jpg','h':'displacement.jpg'},.80),'path':('ground-a58/grass_path_3/',{'c':'diffuse.jpg','n':'normal.jpg','r':'roughness.jpg','h':'displacement.jpg','a':'ao.jpg'},1.0)}
weights=[(1-dirt)*(1-path*.85)*(1-(.22+.23*macro)),(1-dirt)*(1-path*.85)*(.22+.23*macro),dirt*(1-path*.85)*.44,dirt*(1-path*.85)*.56,path*.85]
# Normalize all weights after independently varying terrain coverage.
ww=np.maximum(sum(weights),1e-6);weights=[q/ww for q in weights]
def get(kind,key):
 pre,maps,scale=sources[kind]
 if key not in maps:return np.full((H,W),.92,np.float32)
 p=native/(pre+maps[key]);a=np.asarray(Image.open(p).convert('RGB' if key in ('c','n') else 'L'),np.float32)/255.;u=np.floor(np.mod(x*scale,1)*a.shape[1]).astype(int);v=np.floor(np.mod(z*scale,1)*a.shape[0]).astype(int);return a[v[:,None],u[None,:]]
for key in ['c','n','r','h','a']:
 value=np.zeros((H,W,3) if key in ('c','n') else (H,W),np.float32)
 for i,kind in enumerate(sources):
  v=get(kind,key)
  if key=='c':
   if kind.startswith('lawn'):v=v*np.array([.96,.94,.89],np.float32);lum=np.sum(v*np.array([.2126,.7152,.0722],np.float32),axis=2);v=.85*v+.15*lum[...,None]
   elif kind=='soil':v=v*np.array([.93,.91,.85],np.float32)
   value+=v*weights[i][...,None]
  elif key=='n':value+=(v*2-1)*weights[i][...,None]
  else:value+=v*weights[i]
 if key=='c':
  value*= ( .87+.22*macro[...,None]);Image.fromarray(np.uint8(np.clip(value,0,1)*255+.5)).save(out/'albedo.jpg',quality=94,subsampling=0)
 elif key=='n':
  value/=np.maximum(np.linalg.norm(value,axis=-1,keepdims=True),1e-5);Image.fromarray(np.uint8(np.clip((value+1)*.5,0,1)*255+.5)).save(out/'normal.jpg',quality=94,subsampling=0)
 else:
  # retain high frequency actual displacement and source roughness/AO; height in 16-bit for geometry sampling
  if key=='h':Image.fromarray(np.uint16(np.clip(value,0,1)*65535+.5),'I;16').save(out/'height16.png')
  globals()[{'r':'rough','h':'height','a':'ao'}[key]]=value
 print('A59 baked',key,flush=True)
# Packed AO/rough/height (8-bit) for mobile sampling; 16-bit height remains source proof.
packed=np.stack([ao,rough,height],axis=-1);Image.fromarray(np.uint8(np.clip(packed,0,1)*255+.5)).save(out/'arm-height.png')
files=[{'file':p.name,'bytes':p.stat().st_size,'sha256':hashlib.sha256(p.read_bytes()).hexdigest()} for p in sorted(out.iterdir()) if p.suffix in ['.jpg','.png']];(out/'manifest.json').write_text(json.dumps({'source':'Existing verified CC0 Grass001/004, Ground037, mud_forest plus Poly Haven Grass Path 3; source texture blend based on exact courtyard bed, pond and path geometry.','meters':[31,31.5],'corner':[-17.5,-17.0],'pixels':[W,H],'maps':files,'purpose':'Baked material atlas replaces per-fragment 15+ texture samples. Actual terrain microgeometry independently deforms using height.', 'no_baked_shadows':True},indent=2)+'\n');print('A59 baked maps MB',sum(p['bytes'] for p in files)/1e6,flush=True)
