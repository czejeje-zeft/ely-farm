from pathlib import Path
from PIL import Image,ImageDraw
import numpy as np
from scipy.ndimage import map_coordinates,distance_transform_edt,gaussian_filter
R=Path.cwd();o=R/'assets/source-crop-a16';c=Path.home()/'ely-farm-tools/crop-a16';a=Image.open(c/'lettuce-live.jpg').convert('RGB').resize((450,1000),Image.Resampling.LANCZOS);rgb=np.array(a)/255.
# Two actual leafy margins hand traced from the same CC0 live plant reference.
points=[[(182,444),(168,432),(163,413),(145,417),(139,405),(121,403),(120,388),(108,386),(113,375),(94,365),(95,353),(105,348),(105,338),(116,336),(119,322),(132,318),(145,317),(152,305),(165,309),(178,300),(189,306),(200,296),(209,303),(219,296),(233,299),(235,310),(226,323),(231,335),(216,348),(215,368),(207,382),(203,406),(192,416)],[(277,429),(285,411),(304,409),(306,402),(324,401),(333,394),(347,403),(360,399),(367,410),(382,411),(388,417),(407,416),(418,426),(413,440),(423,449),(411,466),(419,473),(403,483),(402,495),(387,500),(374,514),(361,511),(350,535),(336,540),(320,548),(313,533),(291,532),(289,516),(275,506),(271,482),(265,472),(269,456)]]
ends=[([182,435],[203,299]),([274,429],[386,476])]
for i,poly in enumerate(points):
 mask=Image.new('L',(450,1000));ImageDraw.Draw(mask).polygon(poly,fill=255);mask=np.array(mask)/255.;base=np.array(ends[i][0],float);tip=np.array(ends[i][1],float);v=tip-base;L=np.linalg.norm(v);v/=L;side=np.array([-v[1],v[0]])
 t=np.linspace(-.08,1.24,768);s=np.linspace(-1.05,1.05,512);xy=base[None,None,:]+t[:,None,None]*L*v[None,None,:]+s[None,:,None]*L*side[None,None,:];coords=[xy[:,:,1],xy[:,:,0]]
 cp=np.stack([map_coordinates(rgb[:,:,k],coords,order=1,mode='nearest') for k in range(3)],-1);alpha=map_coordinates(mask,coords,order=1,mode='constant');inside=(alpha>.45)&(cp[:,:,1]>cp[:,:,0]*1.04)&(cp[:,:,1]>cp[:,:,2]*1.04);alpha*=inside;near=distance_transform_edt(~inside,return_distances=False,return_indices=True);cp[~inside]=cp[tuple(near[:,~inside])];lum=cp@np.array([.2126,.7152,.0722]);cp=(cp*.82+lum[:,:,None]*.18)*.73
 f=o/f'lettuce-alpha-{i}.png';Image.fromarray(np.uint8(np.dstack([cp,alpha])*255)).save(f)

# Original curved surfaces with exact photographed alpha, distinct from old opaque specimens.
import math,json,struct,hashlib
OUT=o
textures=[(o/f"lettuce-alpha-{i}.png",o/"leaf-live-normal.jpg") for i in range(2)]
def write_glb(name,variant,leaves,nl,nw):
 rng=np.random.default_rng(16025+variant*37);pos=[];uv=[];idx=[];cols=[];gold=2.39996323
 for j in range(leaves):
  q=j/max(1,leaves-1);a=j*gold+rng.uniform(-.19,.19);height=.075+.115*(1-q);length=.075+.135*q;half=.047+.101*q;tilt=rng.uniform(-.09,.09);off=len(pos);leaf_tint=rng.uniform(.93,1.02)
  for i in range(nl+1):
   t=i/nl;rad=length*(.22*t+.78*t**1.1);y=.012+height*math.sin(t*math.pi*.66)-.065*q*t*t
   width=half*(.88+.12*math.sin(math.pi*t));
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
 images=[{'bufferView':add(f.read_bytes()),'mimeType':'image/png' if f.suffix=='.png' else 'image/jpeg'} for f in textures[variant%2]]
 doc={'asset':{'version':'2.0','generator':'Ely Farm original lettuce mesh; CC0 photographed leaf'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':[{'name':name,'mesh':0}],'meshes':[{'name':name,'primitives':[{'attributes':attrs,'indices':ii,'material':0}]}],'materials':[{'name':'Lettuce photographic leaf','doubleSided':True,'alphaMode':'MASK','alphaCutoff':.44,'pbrMetallicRoughness':{'baseColorTexture':{'index':0},'metallicFactor':0,'roughnessFactor':.69}}],'textures':[{'source':0},{'source':1}],'images':images,'buffers':[{'byteLength':off}],'bufferViews':views,'accessors':access}
 j=json.dumps(doc,separators=(',',':')).encode();j+=b' '*((-len(j))%4);b=b''.join(chunks);f=OUT/(name+'.glb');f.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(j)+8+len(b))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(b),b'BIN\0')+b);return {'asset':'lettuce-alpha-original','file':f.name,'variant':variant,'triangles':len(ix)//3,'bounds_m':(p.max(0)-p.min(0)).tolist(),'sha256':hashlib.sha256(f.read_bytes()).hexdigest(),'source':'original curved surfaces with hand-traced actual CC0 photographed leaf silhouette; no scan claim'}
m=json.loads((o/"manifest.json").read_text(encoding="utf-8"));m["files"]=[r for r in m["files"] if r["asset"]!="lettuce-alpha-original"];
for v in range(2):
 for lod,n,a,b in [("near",23,24,10),("mid",18,12,6),("far",13,6,4)]:m["files"].append(write_glb(f"lettuce-alpha-{v}-{lod}",v,n,a,b))
for v in range(2):
 f=o/f"lettuce-alpha-{v}.png";m["files"].append({"asset":"lettuce-alpha-original","file":f.name,"sha256":hashlib.sha256(f.read_bytes()).hexdigest()})
(o/"manifest.json").write_text(json.dumps(m,indent=2)+"\n",encoding="utf-8")
print("LETTUCE_ALPHA",[(r["file"],r.get("triangles")) for r in m["files"] if r["asset"]=="lettuce-alpha-original"])
