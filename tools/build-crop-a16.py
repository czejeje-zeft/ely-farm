from pathlib import Path
import hashlib, json, math, struct, urllib.request
import numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates, gaussian_filter, distance_transform_edt
ROOT=Path(__file__).resolve().parents[1]; OUT=ROOT/'assets/source-crop-a16'; OUT.mkdir(exist_ok=True)
CACHE=Path.home()/'ely-farm-tools/crop-a16'; CACHE.mkdir(parents=True,exist_ok=True)
SOURCES=[{'file':'lettuce-live.jpg','url':'https://upload.wikimedia.org/wikipedia/commons/b/bd/A_lettuce_plant.jpg','page':'https://commons.wikimedia.org/wiki/File:A_lettuce_plant.jpg','author':'Ndiptambe','license':'CC0 1.0'},{'file':'lettuce-leaves.jpg','url':'https://upload.wikimedia.org/wikipedia/commons/4/44/Fresh_Green_Lettuce_Leaves_on_a_Plate.jpg','page':'https://commons.wikimedia.org/wiki/File:Fresh_Green_Lettuce_Leaves_on_a_Plate.jpg','author':'Uthman salma','license':'CC0 1.0'}]
for s in SOURCES:
 p=CACHE/s['file']
 if not p.exists():p.write_bytes(urllib.request.urlopen(urllib.request.Request(s['url'],headers={'User-Agent':'ElyFarm CC0 asset development czejeje-zeft/ely-farm'}),timeout=40).read())
 s['sha256']=hashlib.sha256(p.read_bytes()).hexdigest()
# Manually selected visible leaf interiors from two real photographs; no generic AI image.
# Row tuples are preview-coordinate samples (base to tip); warp onto an actual curved leaf surface.
rows=[(435,174,187),(423,156,190),(405,146,201),(385,126,210),(365,107,209),(345,122,213),(325,138,219),(309,151,218),(301,170,211)]
rows2=[(675,254,281),(641,243,286),(595,229,283),(550,218,279),(505,213,276),(460,214,271),(420,223,272),(382,232,270),(362,246,269)]
def tex(source,rows,preview_w,preview_h,name):
 a=np.asarray(Image.open(CACHE/source).convert('RGB'),dtype=float)/255
 tt=np.linspace(0,1,768);xx=np.linspace(0,1,512);rs=np.array(rows,float);rp=np.linspace(0,1,len(rows));y=np.interp(tt,rp,rs[:,0])[:,None];l=np.interp(tt,rp,rs[:,1])[:,None];r=np.interp(tt,rp,rs[:,2])[:,None];x=l+(r-l)*xx[None,:];y=np.broadcast_to(y,x.shape);coords=[y*(a.shape[0]-1)/preview_h,x*(a.shape[1]-1)/preview_w]
 rgb=np.stack([map_coordinates(a[:,:,c],coords,order=1,mode='nearest') for c in range(3)],axis=-1)
 # Soft illumination compensation while retaining photographed small veins and color.
 # Remove small nonleaf pixels at the serrated edge by extending nearby green color.
 bad=(rgb[:,:,1]<.15)|(rgb[:,:,1]<rgb[:,:,0]*1.03)|(rgb[:,:,1]<rgb[:,:,2]*1.04)
 if np.any(bad):
  near=distance_transform_edt(bad,return_distances=False,return_indices=True);rgb[bad]=rgb[tuple(near[:,bad])]
 gray=rgb@np.array([.2126,.7152,.0722]); smooth=gaussian_filter(gray,25);rgb*=np.clip((np.mean(smooth)/np.maximum(smooth,.05))**.32,.83,1.18)[:,:,None];rgb=np.clip(rgb,0,1);lum=rgb@np.array([.2126,.7152,.0722]);rgb=(rgb*.83+lum[:,:,None]*.17)*.78
 file=OUT/(name+'-base.jpg');Image.fromarray(np.uint8(rgb*255)).save(file,quality=93)
 h=gaussian_filter(gray,1)-gaussian_filter(gray,9);dy,dx=np.gradient(h);n=np.stack([-dx*19,-dy*19,np.ones_like(h)],-1);n/=np.linalg.norm(n,axis=-1)[:,:,None];normal=OUT/(name+'-normal.jpg');Image.fromarray(np.uint8((n*.5+.5)*255)).save(normal,quality=94)
 return file,normal
textures=[tex('lettuce-live.jpg',rows,450,1000,'leaf-live'),tex('lettuce-leaves.jpg',rows2,721,1000,'leaf-plate')]
# Native GLB embedded PBR: physical meter scale, original topology, photo color/derived detail normal.
def write_glb(name,variant,leaves,nl,nw):
 rng=np.random.default_rng(16025+variant*37);pos=[];uv=[];idx=[];cols=[];gold=2.39996323
 for j in range(leaves):
  q=j/max(1,leaves-1);a=j*gold+rng.uniform(-.19,.19);height=.075+.105*(1-q);length=.065+.15*q;half=.034+.059*q;tilt=rng.uniform(-.09,.09);off=len(pos);leaf_tint=rng.uniform(.93,1.02)
  for i in range(nl+1):
   t=i/nl;rad=length*(.22*t+.78*t**1.1);y=.012+height*math.sin(t*math.pi*.66)-.065*q*t*t
   width=half*(math.sin(math.pi*t)**.38+.012)*(1+.075*math.sin(t*28+j));
   for k in range(nw+1):
    s=k/nw*2-1;ruff=(.0015+.0025*q)*math.sin(t*24+s*4+j)*abs(s)**2*math.sin(math.pi*t);sw=s*width
    yy=y+.021*q*s*s*math.sin(math.pi*t)+ruff+tilt*sw-.0015*math.sin(t*9)*math.exp(-abs(s)*7)
    bend=.013*math.sin(t*math.pi)*math.sin(j*8.2);x=math.cos(a)*rad-math.sin(a)*(sw+bend);z=math.sin(a)*rad+math.cos(a)*(sw+bend)
    pos.append((x,yy,z));uv.append((k/nw,t));g=(.76+.20*(1-q))*leaf_tint;cols.append((g, min(1,g*1.08),g*.87,1))
  for i in range(nl):
   for k in range(nw):
    r=off+i*(nw+1)+k;idx.extend((r,r+1,r+nw+2,r,r+nw+2,r+nw+1))
 p=np.asarray(pos,dtype=np.float32);ix=np.asarray(idx,dtype=np.uint32);tri=ix.reshape(-1,3);normal=np.zeros_like(p);cross=np.cross(p[tri[:,1]]-p[tri[:,0]],p[tri[:,2]]-p[tri[:,0]])
 for k in range(3):np.add.at(normal,tri[:,k],cross)
 normal/=np.maximum(np.linalg.norm(normal,axis=1)[:,None],1e-10);min_y=p[:,1].min();p[:,1]-=min_y
 chunks=[];views=[];access=[];off=0
 def add(b,target=None):
  nonlocal off
  b=bytes(b);v={'buffer':0,'byteOffset':off,'byteLength':len(b)}
  if target:v['target']=target
  views.append(v);chunks.append(b+b'\0'*((-len(b))%4));off+=len(chunks[-1]);return len(views)-1
 def attr(ar,typ,comp,target):
  ar=np.asarray(ar,dtype=np.float32 if comp==5126 else np.uint32);a={'bufferView':add(ar.tobytes(),target),'componentType':comp,'count':len(ar),'type':typ}
  if len(ar.shape)>1:a.update(min=ar.min(0).tolist(),max=ar.max(0).tolist())
  access.append(a);return len(access)-1
 attrs={'POSITION':attr(p,'VEC3',5126,34962),'NORMAL':attr(normal,'VEC3',5126,34962),'TEXCOORD_0':attr(uv,'VEC2',5126,34962),'COLOR_0':attr(cols,'VEC4',5126,34962)};ii=attr(ix,'SCALAR',5125,34963)
 images=[{'bufferView':add(f.read_bytes()),'mimeType':'image/jpeg'} for f in textures[variant%2]]
 doc={'asset':{'version':'2.0','generator':'Ely Farm original lettuce mesh; CC0 photographed leaf'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':[{'name':name,'mesh':0}],'meshes':[{'name':name,'primitives':[{'attributes':attrs,'indices':ii,'material':0}]}],'materials':[{'name':'Lettuce photographic leaf','doubleSided':True,'pbrMetallicRoughness':{'baseColorTexture':{'index':0},'metallicFactor':0,'roughnessFactor':.69},'normalTexture':{'index':1,'scale':.32}}],'textures':[{'source':0},{'source':1}],'images':images,'buffers':[{'byteLength':off}],'bufferViews':views,'accessors':access}
 j=json.dumps(doc,separators=(',',':')).encode();j+=b' '*((-len(j))%4);b=b''.join(chunks);f=OUT/(name+'.glb');f.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(j)+8+len(b))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(b),b'BIN\0')+b);return {'asset':'lettuce-original','file':f.name,'variant':variant,'triangles':len(ix)//3,'bounds_m':(p.max(0)-p.min(0)).tolist(),'sha256':hashlib.sha256(f.read_bytes()).hexdigest(),'source':'original geometry with CC0 photograph color and luminance-derived normal; no photogrammetry claim'}
files=[]
for v in range(2):
 for lod,n,a,b in [('near',22,30,12),('mid',18,14,8),('far',13,7,5)]:files.append(write_glb(f'lettuce-{v}-{lod}',v,n,a,b))
for lod in range(3):
 src=CACHE/f'tevy-tomato-{lod}.glb';url=f'https://tevy.dev/models/caged-tomato-plant/v1/lod{lod}.glb'
 if not src.exists():src.write_bytes(urllib.request.urlopen(url,timeout=30).read())
 b=src.read_bytes();assert b[:4]==b'glTF';f=OUT/f'tomato-caged-lod{lod}.glb';f.write_bytes(b);files.append({'asset':'tomato-caged','file':f.name,'source_url':url,'page':'https://tevy.dev/models/caged-tomato-plant','license':'CC0 1.0','triangles':[13340,6456,2512][lod],'sha256':hashlib.sha256(b).hexdigest()})
for a,b in textures:
 for f in (a,b):files.append({'asset':'leaf-texture','file':f.name,'sha256':hashlib.sha256(f.read_bytes()).hexdigest()})
(OUT/'manifest.json').write_text(json.dumps({'sources':SOURCES,'files':files,'review':'candidate only; original leaf photo warp and tevy CC0 objects separately reviewed before integration'},indent=2)+'\n',encoding='utf-8')
print('CROP_A16_ASSETS',[(r['file'],r.get('triangles')) for r in files])
