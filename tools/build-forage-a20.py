from pathlib import Path
import numpy as np,math,struct,json,hashlib,importlib.util
from PIL import Image
from scipy.ndimage import gaussian_filter
R=Path(__file__).resolve().parents[1];O=R/'assets/source-forage-a20';O.mkdir(exist_ok=True)
sp=importlib.util.spec_from_file_location("a19",R/'tools/build-feedbank-a19.py');a19=importlib.util.module_from_spec(sp);sp.loader.exec_module(a19);Geo=a19.Geo
rng=np.random.default_rng(62019)
# Procedurally authored tarp microtexture, no claim of scanned material.
n=768;y,x=np.mgrid[0:n,0:n].astype(float)/n
grain=gaussian_filter(rng.normal(0,1,(n,n)),.8);fold=gaussian_filter(rng.normal(0,1,(n,n)),12)
weave=.018*(np.sin(x*math.tau*166)+np.sin(y*math.tau*166));v=.31+.037*grain+.08*fold+weave
rgb=np.stack([v*.23,v*.27,v*.24],-1);Image.fromarray(np.uint8(np.clip(rgb,0,1)*255)).save(O/'tarp-diffuse.jpg',quality=91)
dy,dx=np.gradient(grain*.04+weave);norm=np.stack([-dx*4,-dy*4,np.ones_like(dx)],-1);norm/=np.linalg.norm(norm,axis=-1)[...,None];Image.fromarray(np.uint8((norm*.5+.5)*255)).save(O/'tarp-normal.jpg',quality=91)
# Reed photograph-derived chopped-fibre atlas. Random rotated square samples remove directional roof bands.
src=Image.open(R/'assets/source-feedbank-a19/reed_roof_03-diffuse.jpg').convert('RGB');src=np.asarray(src.resize((1024,1024)),float)/255
canvas=np.zeros((768,768,3));weights=np.zeros((768,768,1));ws=128
for i in range(0,768,64):
 for j in range(0,768,64):
  a,b=rng.integers(0,1024-ws,2);patch=src[a:a+ws,b:b+ws].copy();patch=np.rot90(patch,int(rng.integers(0,4)));yy,xx=np.mgrid[0:ws,0:ws];w=np.sin(np.pi*(xx+.5)/ws)**2*np.sin(np.pi*(yy+.5)/ws)**2
  hh=min(ws,768-i);ww=min(ws,768-j);canvas[i:i+hh,j:j+ww]+=patch[:hh,:ww]*w[:hh,:ww,None];weights[i:i+hh,j:j+ww]+=w[:hh,:ww,None]
canvas/=np.maximum(weights,1e-10);lum=canvas@np.array([.2126,.7152,.0722]);
straw=np.clip(canvas*np.array([1.02,.89,.60]),0,1);Image.fromarray(np.uint8(straw*255)).save(O/"straw-diffuse.jpg",quality=93)
rgb=np.stack([lum*.64,lum*.61,lum*.32],-1);Image.fromarray(np.uint8(np.clip(rgb,0,1)*255)).save(O/'forage-diffuse.jpg',quality=93)
dy,dx=np.gradient(lum);norm=np.stack([-dx*7,-dy*7,np.ones_like(dx)],-1);norm/=np.linalg.norm(norm,axis=-1)[...,None];Image.fromarray(np.uint8((norm*.5+.5)*255)).save(O/'forage-normal.jpg',quality=91);Image.fromarray(np.uint8((norm*.5+.5)*255)).save(O/'straw-normal.jpg',quality=91)
def pile_height(x,z):
 qx=abs(x)/2.35;qz=abs(z)/1.78
 return .72*(max(0,1-max(qx,qz)**9)**.51)+.014*math.sin(x*4.3+z*2.7)+.009*math.sin(x*11-z*9)
def cover(lod):
 g=Geo();p=[];uv=[];c=[];nr,nc=[(71,61),(35,31),(15,13)][lod]
 for j in range(nr):
  for k in range(nc):
   x=(j/(nr-1)*2-1)*2.42;z=(k/(nc-1)*2-1)*1.86
   h=pile_height(x,z)+.025
   # Irregular narrow folds taper, not periodic inflated waves.
   for i,(a,b,width,amp) in enumerate([(-1.6,.22,.052,.045),(-.88,-.17,.075,.035),(-.25,.30,.043,.026),(.54,-.24,.07,.045),(1.48,.12,.06,.036)]):
    line=x-(a+b*z+.045*math.sin(z*2.8+i));h+=amp*math.exp(-(line/width)**2)*(.45+.55*math.cos(z*1.1+i)**2)
   h+=.013*math.sin(z*7.3+x*1.9)*math.exp(-((abs(z)-1.65)/.22)**2)
   h=max(.02,h);p.append([x,h,z]);uv.append((x*1.2,z*1.2));q=.89+.08*math.sin(x*3+z*2);c.append((q,q,q,1))
 g.grid(p,uv,c,nr,nc);return [g]
def pile(lod):
 g=Geo();fib=Geo();p=[];uv=[];c=[];nr,nc=[(61,51),(27,23),(11,9)][lod];r=np.random.default_rng(8201)
 for j in range(nr):
  for k in range(nc):
   x=(j/(nr-1)*2-1)*2.35;z=(k/(nc-1)*2-1)*1.78;h=max(0,pile_height(x,z));p.append([x,h,z]);uv.append((x*1.5,z*1.5));q=.83+.13*r.random();c.append((q,q,q,1))
 g.grid(p,uv,c,nr,nc)
 for k in range([1500,260,0][lod]):
  x=r.uniform(-2.26,2.26);z=r.uniform(-1.70,1.70);h=max(.003,pile_height(x,z));a=np.array([x,h,z]);t=r.uniform(0,math.tau);lf=r.uniform(.025,.10);b=a+np.array([np.cos(t)*lf,r.uniform(.005,.024),np.sin(t)*lf]);col=r.uniform(.65,.94)*np.array([.52,.45,.17]);fib.tube(a,b,r.uniform(.0009,.0018),3,col)
 return [g,fib]
def tire(lod):
 g=Geo();tread=Geo();p=[];uv=[];c=[];seg=[96,48,24][lod];ring=[20,12,8][lod]
 for i in range(seg+1):
  a=i/seg*math.tau
  for j in range(ring+1):
   t=j/ring*math.tau;rad=.237+.080*np.cos(t)
   # Tread rises in blocks around the outer shoulders, with two central grooves.
   outer=max(0,np.cos(t))**3;rib=(.0045*max(0,np.cos(a*32+np.sin(t)*3)) if lod<2 else 0)*outer
   rad+=rib;h=.102+.095*np.sign(np.sin(t))*abs(np.sin(t))**.60;p.append([rad*np.cos(a),h,rad*np.sin(a)]);uv.append((i/seg,j/ring));q=.78+.15*np.sin(a*17)**2;c.append((.090*q,.096*q,.091*q,1))
 g.grid(p,uv,c,seg+1,ring+1)
 if lod<2:
  # Embossed sidewall rings around the bead and shoulder.
  for radius,h in [(.198,.181),(.213,.193),(.270,.191),(.281,.181)]:
   for i in range(seg):
    a=i/seg*math.tau;b=(i+1)/seg*math.tau
    tread.tube([radius*np.cos(a),h,radius*np.sin(a)],[radius*np.cos(b),h,radius*np.sin(b)],.0025,5,(.074,.080,.076))
  # Raised tread blocks arranged in four staggered rows around the true sidewall.
  for r,y in enumerate([.045,.082,.120,.158]):
   for i in range(36 if lod==0 else 22):
    a=(i+.33*(r%2))/(36 if lod==0 else 22)*math.tau;rad=.315-.011*(abs(y-.102)/.06)
    u=np.array([np.cos(a),0,np.sin(a)]);v=np.array([-np.sin(a),0,np.cos(a)]);center=u*rad+[0,y,0]
    q=[center-v*.018+[0,-.013,0],center+v*.018+[0,-.013,0],center-v*.015+[0,.013,0]+u*.010,center+v*.015+[0,.013,0]+u*.010]
    tread.grid(q,[(0,0),(1,0),(0,1),(1,1)],[(.10,.11,.105,1)]*4,2,2)
 return [g,tread]
def export(name,lod):
 meshes={'silage-cover':cover,'chopped-forage':pile,'tire-weight':tire,'straw-bale-a20':a19.bale}[name](lod);views=[];access=[];chunks=[];offset=0;images=[];textures=[]
 def add(b,target=None):
  nonlocal offset
  b=bytes(b);v={'buffer':0,'byteOffset':offset,'byteLength':len(b)}
  if target:v['target']=target
  views.append(v);chunks.append(b+b'\0'*((-len(b))%4));offset+=len(chunks[-1]);return len(views)-1
 def attr(ar,typ,ctype,target):
  ar=np.asarray(ar,dtype=np.float32 if ctype==5126 else np.uint32);v={'bufferView':add(ar.tobytes(),target),'componentType':ctype,'count':len(ar),'type':typ}
  if len(ar.shape)>1:v.update(min=ar.min(0).tolist(),max=ar.max(0).tolist())
  access.append(v);return len(access)-1
 def tex(path):
  images.append({'bufferView':add(path.read_bytes()),'mimeType':'image/jpeg'});textures.append({'source':len(images)-1});return len(textures)-1
 def photo(matname,base,rough):
  return {'name':matname,'doubleSided':True,'pbrMetallicRoughness':{'baseColorTexture':{'index':tex(O/(base+'-diffuse.jpg'))},'roughnessFactor':rough,'metallicFactor':0},'normalTexture':{'index':tex(O/(base+'-normal.jpg')),'scale':.4}}
 def plain(matname,rough):return {'name':matname,'doubleSided':True,'pbrMetallicRoughness':{'roughnessFactor':rough,'metallicFactor':0}}
 mats=[photo('wrinkled polyethylene cover','tarp',.58)] if name=='silage-cover' else ([photo('chopped forage texture derived from CC0 reed','forage',.87),plain('actual scattered fine chopped stems',.9)] if name=='chopped-forage' else ([photo('compressed straw photo-derived variation','straw',.9),plain('individual straw fibres',.92),plain('twine',.9)] if name=='straw-bale-a20' else [plain('weathered black tyre',.78),plain('embossed rubber and tread',.81)]))
 ps=[];total=0
 for i,m in enumerate(meshes):
  if not m.p:continue
  p=np.array(m.p,dtype=np.float32);ix=np.array(m.i,dtype=np.uint32);tri=ix.reshape(-1,3);n=np.zeros_like(p);q=np.cross(p[tri[:,1]]-p[tri[:,0]],p[tri[:,2]]-p[tri[:,0]])
  for j in range(3):np.add.at(n,tri[:,j],q)
  n/=np.maximum(np.linalg.norm(n,axis=1)[:,None],1e-8);attrs={'POSITION':attr(p,'VEC3',5126,34962),'NORMAL':attr(n,'VEC3',5126,34962),'TEXCOORD_0':attr(m.uv,'VEC2',5126,34962),'COLOR_0':attr(m.c,'VEC4',5126,34962)};ps.append({'attributes':attrs,'indices':attr(ix,'SCALAR',5125,34963),'material':i});total+=len(ix)//3
 key=f'{name}-lod{lod}';doc={'asset':{'version':'2.0','generator':'Ely Farm original procedural mesh; tarp original, reed CC0 derived texture'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':[{'name':key,'mesh':0}],'meshes':[{'name':key,'primitives':ps}],'materials':mats,'buffers':[{'byteLength':offset}],'bufferViews':views,'accessors':access}
 if textures:doc.update(textures=textures,images=images)
 j=json.dumps(doc,separators=(',',':')).encode();j+=b' '*((-len(j))%4);b=b''.join(chunks);p=O/(key+'.glb');p.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(j)+8+len(b))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(b),b'BIN\0')+b)
 return {'asset':name,'file':p.name,'triangles':total,'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'note':'Original geometry; tarp and tyre procedural, forage photo-derived approximation from CC0 Poly Haven reed_roof_03, no silage photograph.'}
m={'files':[export(name,lod) for name in ['silage-cover','chopped-forage','tire-weight','straw-bale-a20'] for lod in range(3)],'sources':[{'page':'https://polyhaven.com/a/reed_roof_03','license':'CC0','sha256':hashlib.sha256((R/'assets/source-feedbank-a19/reed_roof_03-diffuse.jpg').read_bytes()).hexdigest(),'derivative':'randomly reoriented photo patches and colour adjustment, not verified silage scan'}]}
for f in sorted(O.glob('*.jpg')):m['files'].append({'file':f.name,'sha256':hashlib.sha256(f.read_bytes()).hexdigest()})
(O/'manifest.json').write_text(json.dumps(m,indent=2)+'\n',encoding='utf-8');print([(r['file'],r.get('triangles')) for r in m['files']])
