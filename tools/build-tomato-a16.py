from pathlib import Path
import json,hashlib,struct,math,urllib.request
import numpy as np
from PIL import Image,ImageDraw
from scipy.ndimage import map_coordinates,distance_transform_edt,gaussian_filter
R=Path(__file__).resolve().parents[1];out=R/'assets/source-crop-a16';cache=Path.home()/'ely-farm-tools/crop-a16';source=cache/'tomato-live.jpg'
url='https://upload.wikimedia.org/wikipedia/commons/0/0d/Tomato_plant_leaves.jpg'
if not source.exists():source.write_bytes(urllib.request.urlopen(urllib.request.Request(url,headers={'User-Agent':'ElyFarm original CC0 crop modeling czejeje-zeft/ely-farm'}),timeout=30).read())
a=Image.open(source).convert('RGB');a=a.resize((667,1000),Image.Resampling.LANCZOS);rgb=np.asarray(a,dtype=np.float32)/255
# Explicit hand-traced silhouette of the central lower-left tomato leaflet.
poly=[(288,536),(310,538),(327,548),(344,572),(351,609),(350,636),(360,657),(347,673),(332,680),(330,713),(318,740),(290,754),(266,785),(244,803),(220,825),(193,843),(177,816),(170,790),(163,764),(160,737),(157,716),(151,686),(155,664),(173,643),(185,633),(163,622),(160,608),(170,592),(195,578),(219,570),(211,553),(233,537),(260,524),(273,529)]
mask=Image.new('L',(667,1000));ImageDraw.Draw(mask).polygon(poly,fill=255);mask=np.asarray(mask,dtype=np.float32)/255
base=np.array([291.,538.]);tip=np.array([193.,843.]);axis=tip-base;length=np.linalg.norm(axis);axis/=length;side=np.array([-axis[1],axis[0]])
# Flatten photographic leaflet on a texture plane; preserve exact silhouette.
t=np.linspace(-.025,1.035,512);s=np.linspace(-.39,.39,384);xy=base[None,None,:]+t[:,None,None]*length*axis[None,None,:]+s[None,:,None]*length*side[None,None,:]
coords=[xy[:,:,1],xy[:,:,0]];c=np.stack([map_coordinates(rgb[:,:,k],coords,order=1,mode='nearest') for k in range(3)],-1);alpha=map_coordinates(mask,coords,order=1,mode='constant')
inside=alpha>.6;near=distance_transform_edt(~inside,return_distances=False,return_indices=True);c[~inside]=c[tuple(near[:,~inside])]
# Backlit photo is intentionally darkened and cooled into diffuse approximation;
# not a measured PBR scan. Preserve the source vein structure and variation.
c=np.clip(c*np.array([.56,.64,.50]),0,1);f=out/'tomato-leaf-photo.png';Image.fromarray(np.uint8(np.dstack([c,alpha])*255)).save(f)
g=gaussian_filter(c@np.array([.2126,.7152,.0722]),1.0);h=g-gaussian_filter(g,6);dy,dx=np.gradient(h);n=np.stack([-dx*10,-dy*10,np.ones_like(h)],-1);n/=np.linalg.norm(n,axis=-1)[:,:,None];nf=out/'tomato-leaf-normal.jpg';Image.fromarray(np.uint8((n*.5+.5)*255)).save(nf,quality=92)
class Mesh:
 def __init__(self):self.p=[];self.n=[];self.uv=[];self.col=[];self.i=[]
 def add_grid(self,p,uv,col,nr,nc):
  off=len(self.p);self.p.extend(p);self.uv.extend(uv);self.col.extend(col)
  for i in range(nr-1):
   for k in range(nc-1):
    j=off+i*nc+k;self.i.extend([j,j+1,j+nc+1,j,j+nc+1,j+nc])
 def cylinder(self,a,b,r0,r1,col,segs=8):
  a=np.array(a);b=np.array(b);axis=b-a;axis=axis/np.linalg.norm(axis);ref=np.array([0.,0.,1.]) if abs(axis[2])<.9 else np.array([1.,0.,0.]);x=np.cross(axis,ref);x/=np.linalg.norm(x);z=np.cross(x,axis);p=[];uv=[];cols=[]
  for i,(pos,r) in enumerate([(a,r0),(b,r1)]):
   for j in range(segs+1):
    th=j/segs*2*np.pi;p.append(pos+r*(np.cos(th)*x+np.sin(th)*z));uv.append((j/segs,i));cols.append(col)
  self.add_grid(p,uv,cols,2,segs+1)
 def fruit(self,p0,r,ripe,rand,segments=20,rings=12):
  p=[];uv=[];col=[];base=np.array([.72,.045,.017]) if ripe==2 else (np.array([.54,.18,.025]) if ripe==1 else np.array([.21,.37,.035]));
  for i in range(rings+1):
   phi=i/rings*np.pi
   for j in range(segments+1):
    th=j/segments*2*np.pi;lobes=1.0+.044*np.cos(th*5+rand)*np.sin(phi)**2;rr=r*lobes;py=r*.86*np.cos(phi)-.006*np.exp(-(phi/.28)**2)
    p.append(np.array(p0)+[rr*np.sin(phi)*np.cos(th),py,rr*np.sin(phi)*np.sin(th)]);uv.append((j/segments,i/rings));green=.13*np.exp(-(phi/.45)**2) if ripe else .02;shade=.90+.10*np.sin(phi)**2;col.append((*np.clip(base*shade+[0.,green,0.],0,1),1.))
  self.add_grid(p,uv,col,rings+1,segments+1)
 def leaf(self,p0,forward,L,width,tilt,curl,tint,nr,nc):
  axis=np.array(forward);axis/=np.linalg.norm(axis);side=np.cross(axis,[0.,1.,0.]);side/=np.linalg.norm(side);normal=np.cross(side,axis);p=[];uv=[];col=[]
  for i in range(nr):
   t=i/(nr-1)
   for j in range(nc):
    q=(j/(nc-1)*2-1);h=curl*np.sin(t*np.pi)+.012*q*q*np.sin(t*np.pi)+.002*np.sin(t*20+tilt)*q*q;sw=width*q;p.append(np.array(p0)+axis*L*t+side*sw+normal*h);uv.append((j/(nc-1),t));col.append(tint)
  self.add_grid(p,uv,col,nr,nc)
def model(lod):
 rng=np.random.default_rng(78137);leaf=Mesh();stem=Mesh();fruit=Mesh();calyx=Mesh();height=1.55;stem_color=(.23,.36,.08,1.);c_color=(.16,.29,.035,1.);seg=[10,7,5][lod];nr,nc=[(12,7),(7,4),(4,3)][lod]
 def trunk(y):return np.array([.025*np.sin(y*6),y,.025*np.sin(y*4+1)])
 for i in range(18):
  y0=i/18*height;y1=(i+1)/18*height;stem.cylinder(trunk(y0),trunk(y1),.013*(1-y0/height)+.004,.013*(1-y1/height)+.004,stem_color,seg)
 # 16 pinnately compound leaves with branching petioles, not a uniform planar ring.
 for k in range(22):
  y=.14+k*.060;ang=k*2.399+rng.uniform(-.20,.20);direction=np.array([np.cos(ang),0,np.sin(ang)]);side=np.array([-np.sin(ang),0,np.cos(ang)]);start=trunk(y)
  length=(.40-.13*(y/height))*rng.uniform(.9,1.08);rise=rng.uniform(-.12,.11)*(1-y/height)+.015;qpts=[start,start+direction*length*.31+[0,rise*.5,0],start+direction*length*.65+[0,rise,0],start+direction*length+[0,rise-.025,0]]
  for j in range(3):stem.cylinder(qpts[j],qpts[j+1],.006-j*.0012,.004-j*.0008,stem_color,seg)
  pairs=4 if lod<2 else 3
  for pair in range(pairs):
   t=.24+pair*.165;base=start+direction*length*t+[0,rise*t,0]
   for sign in [-1.,1.]:
    forward=direction*.50+side*sign*.90+[0,rng.uniform(-.49,.23),0];forward/=np.linalg.norm(forward);pet=base+forward*.024;stem.cylinder(base,pet,.0024,.0015,stem_color,seg)
    L=(.19-.022*pair)*rng.uniform(.85,1.14);shade=rng.uniform(.82,1.08);leaf.leaf(pet,forward,L,L*.47,ang,.025,(shade,.95*shade,.77*shade,1),nr,nc)
  forward=direction+[0,-.30,0];leaf.leaf(qpts[-1],forward,.17,.077,ang,.017,(.86,1,.82,1),nr,nc)
 # Five fruit trusses: ripe lower clusters, green upper clusters. True stems and sepals.
 for i in range(5):
  y=.32+i*.227;ang=i*2.1+.5;direction=np.array([np.cos(ang),0,np.sin(ang)]);side=np.array([-np.sin(ang),0,np.cos(ang)]);a=trunk(y);b=a+direction*.13+[0,.03,0];stem.cylinder(a,b,.004,.003,stem_color,seg)
  for j in range(3+(i%2)):
   q=b+direction*(.035*j)+side*(.055*(j%2*2-1));stem.cylinder(b,q,.0025,.0018,stem_color,seg);r=rng.uniform(.027,.039)*(1-.09*i);p=q+[0,-.052-r,0];top=p+[0,r*.82,0];stem.cylinder(q,top,.003,.002,stem_color,seg);fruit.fruit(p,r,2 if i<2 else (1 if i==2 else 0),rng.random()*6,[24,14,8][lod],[14,9,5][lod]);
   # Sepal blades visible at the fruit shoulder.
   for k in range(5):
    a=k*2*np.pi/5;v=np.array([np.cos(a),-.22,np.sin(a)]);tip=top+v*r*.8;ss=np.array([-np.sin(a),0,np.cos(a)])*.006
    off=len(calyx.p);calyx.p.extend([top,top+v*r*.35+ss,tip,top+v*r*.35-ss]);calyx.uv.extend([(0,0),(0,1),(1,1),(1,0)]);calyx.col.extend([c_color]*4);calyx.i.extend([off,off+1,off+2,off,off+2,off+3])
 # Trellis stake and simple tie points, not a huge decorative cage.
 for i in range(9):stem.cylinder([-.10,i*.18,-.07],[-.10,(i+1)*.18,-.07],.009,.009,(.30,.23,.12,1),seg)
 for y in [.32,.78,1.22]:stem.cylinder([-.1,y,-.07],trunk(y),.0025,.0025,(.54,.43,.25,1),seg)
 return [leaf,stem,fruit,calyx]
def export(lod):
 ms=model(lod);views=[];access=[];chunks=[];offset=0
 def add(b,target=None):
  nonlocal offset
  b=bytes(b);v={'buffer':0,'byteOffset':offset,'byteLength':len(b)}
  if target:v['target']=target
  views.append(v);chunks.append(b+b'\0'*((-len(b))%4));offset+=len(chunks[-1]);return len(views)-1
 def attr(ar,typ,ctype,target):
  ar=np.asarray(ar,dtype=np.float32 if ctype==5126 else np.uint32);v={'bufferView':add(ar.tobytes(),target),'componentType':ctype,'count':len(ar),'type':typ}
  if len(ar.shape)>1:v.update(min=ar.min(0).tolist(),max=ar.max(0).tolist())
  access.append(v);return len(access)-1
 ps=[];total=0
 for i,m in enumerate(ms):
  p=np.array(m.p,dtype=np.float32);ix=np.array(m.i,dtype=np.uint32);tri=ix.reshape(-1,3);n=np.zeros_like(p);q=np.cross(p[tri[:,1]]-p[tri[:,0]],p[tri[:,2]]-p[tri[:,0]])
  for j in range(3):np.add.at(n,tri[:,j],q)
  n/=np.maximum(np.linalg.norm(n,axis=1)[:,None],1e-8);attrs={'POSITION':attr(p,'VEC3',5126,34962),'NORMAL':attr(n,'VEC3',5126,34962),'TEXCOORD_0':attr(m.uv,'VEC2',5126,34962),'COLOR_0':attr(m.col,'VEC4',5126,34962)};ps.append({'attributes':attrs,'indices':attr(ix,'SCALAR',5125,34963),'material':i});total+=len(ix)//3
 images=[{'bufferView':add(f.read_bytes()),'mimeType':'image/png'},{'bufferView':add(nf.read_bytes()),'mimeType':'image/jpeg'}];mats=[{'name':'real photographed tomato leaflet','alphaMode':'MASK','alphaCutoff':.43,'doubleSided':True,'pbrMetallicRoughness':{'baseColorTexture':{'index':0},'roughnessFactor':.68,'metallicFactor':0},'normalTexture':{'index':1,'scale':.22}}]
 for name,rough in [('stem and stake',.80),('ripe and unripened fruit',.34),('fruit sepals',.78)]:mats.append({'name':name,'doubleSided':True,'pbrMetallicRoughness':{'roughnessFactor':rough,'metallicFactor':0}})
 name=f'tomato-original-lod{lod}';doc={'asset':{'version':'2.0','generator':'Ely Farm original compound-leaf botany; CC0 photographic leaf alpha'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':[{'name':name,'mesh':0}],'meshes':[{'name':name,'primitives':ps}],'materials':mats,'textures':[{'source':0},{'source':1}],'images':images,'buffers':[{'byteLength':offset}],'bufferViews':views,'accessors':access};j=json.dumps(doc,separators=(',',':')).encode();j+=b' '*((-len(j))%4);b=b''.join(chunks);p=out/(name+'.glb');p.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(j)+8+len(b))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(b),b'BIN\0')+b);return {'asset':'tomato-original','file':p.name,'triangles':total,'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'source':'original stems, compound foliage, fruits, support and photo-derived leaf alpha; not a photogrammetry scan'}
mp=out/'manifest.json';m=json.loads(mp.read_text(encoding='utf-8'));m['sources']=[s for s in m['sources'] if s['file']!='tomato-live.jpg'];m['sources'].append({'file':'tomato-live.jpg','url':url,'page':'https://commons.wikimedia.org/wiki/File:Tomato_plant_leaves.jpg','author':'Jahra Tasfia Reza','license':'CC0 1.0','sha256':hashlib.sha256(source.read_bytes()).hexdigest()});m['files']=[r for r in m['files'] if r['asset']!='tomato-original'];m['files']+= [export(i) for i in range(3)];m['files']+=[{'asset':'tomato-original','file':p.name,'sha256':hashlib.sha256(p.read_bytes()).hexdigest()} for p in [f,nf]];mp.write_text(json.dumps(m,indent=2)+'\n',encoding='utf-8');print('TOMATO_ORIGINAL',[(r['file'],r.get('triangles')) for r in m['files'] if r['asset']=='tomato-original'])
