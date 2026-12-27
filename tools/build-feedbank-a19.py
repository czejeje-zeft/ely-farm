from pathlib import Path
import hashlib,json,struct,math
import numpy as np
R=Path(__file__).resolve().parents[1];O=R/'assets/source-feedbank-a19'
wood=R/'assets/source-house-a15/materials/wood_floor'
class Geo:
 def __init__(self):self.p=[];self.uv=[];self.c=[];self.i=[]
 def grid(self,p,uv,c,nr,nc,flip=False):
  off=len(self.p);self.p.extend(p);self.uv.extend(uv);self.c.extend(c)
  for a in range(nr-1):
   for b in range(nc-1):
    j=off+a*nc+b;t=[j,j+1,j+nc+1,j,j+nc+1,j+nc];self.i.extend(t if not flip else [t[0],t[2],t[1],t[3],t[5],t[4]])
 def rounded(self,center,sz,rad,n,tint,seed=0,wrinkle=0,UVscale=1):
  # Six patches share the rounded-box solution; actual rounded volume rather than bevel shader.
  rng=np.random.default_rng(seed);half=np.asarray(sz)/2;ctr=np.asarray(center)
  for axis in range(3):
   a=(axis+1)%3;b=(axis+2)%3
   for sign in (-1,1):
    ps=[];uv=[];col=[]
    for j in range(n+1):
     for k in range(n+1):
      q=np.zeros(3);q[axis]=sign*half[axis];q[a]=(j/n*2-1)*half[a];q[b]=(k/n*2-1)*half[b]
      core=np.clip(q,-half+rad,half-rad);d=q-core;norm=d/max(np.linalg.norm(d),1e-8);pt=core+norm*rad
      # Closed sack folds with stable spatial wave, all faces match at borders.
      w=wrinkle*(.52*np.sin(pt[0]*43+pt[1]*23+pt[2]*19)+.25*np.sin(pt[0]*83-pt[2]*41))
      pt+=norm*w
      if wrinkle>0 and sz[0]<.7 and sz[1]>.1:
       pinch=1.-.24*(abs(pt[0])/half[0])**3;pt[1]*=pinch;pt[2]*=1.-.13*(abs(pt[0])/half[0])**4
       pt[1]+=.009*np.sin(pt[0]*15+pt[2]*9)
      ps.append(ctr+pt);uv.append((j/n*sz[a]*UVscale,k/n*sz[b]*UVscale));v=.94+.06*np.sin(pt[0]*24+pt[2]*11);col.append((*np.clip(np.array(tint)*v,0,1),1))
    self.grid(ps,uv,col,n+1,n+1,sign>0)
 def tube(self,a,b,r,segments,tint):
  a=np.asarray(a);b=np.asarray(b);d=b-a;d/=max(np.linalg.norm(d),1e-8);ref=np.array([0.,1.,0.]) if abs(d[1])<.87 else np.array([1.,0.,0.]);x=np.cross(d,ref);x/=np.linalg.norm(x);z=np.cross(d,x);p=[];uv=[];c=[]
  for i,node in enumerate([a,b]):
   for j in range(segments+1):
    t=j/segments*math.tau;p.append(node+r*(x*np.cos(t)+z*np.sin(t)));uv.append((j/segments,i));c.append((*tint,1))
  self.grid(p,uv,c,2,segments+1)
def sack(lod):
 body=Geo();seam=Geo();rng=np.random.default_rng(901)
 body.rounded([0,.107,0],[.64,.205,.39],.078,[24,14,7][lod],(.78,.72,.60),wrinkle=.008,UVscale=2.3)
 # Sewn flattened end seams, stripe and thread stitches, never a rigid cube.
 for x in [-.296,.296]:
  seam.rounded([x,.094,0],[.072,.038,.334],.012,[10,6,3][lod],(.55,.42,.26),wrinkle=.001,UVscale=2.3)
  if lod==0:
   for z in np.linspace(-.14,.14,30):
    seam.tube([x-.020,.114,z-.002],[x+.020,.114,z+.003],.0011,4,(.64,.53,.34))
 return [body,seam]
def bale(lod):
 body=Geo();fiber=Geo();twine=Geo();body.rounded([0,.348,0],[1.6,.692,1.18],.09,[20,9,5][lod],(.83,.76,.56),wrinkle=.010,UVscale=2.4)
 rng=np.random.default_rng(2794)
 # Short individual plant stems embedded in all visible faces; orientation jitter, colour and dry ends.
 for axis,sign,count in [(1,1,[2200,370,0][lod]),(0,-1,[650,120,0][lod]),(0,1,[650,120,0][lod]),(2,-1,[1050,180,0][lod]),(2,1,[1050,180,0][lod])]:
  a=(axis+1)%3;b=(axis+2)%3;half=np.array([.8,.346,.59]);ctr=np.array([0,.348,0.])
  for k in range(count):
   p=np.zeros(3);p[axis]=sign*(half[axis]-.022);p[a]=rng.uniform(-half[a]+.08,half[a]-.08);p[b]=rng.uniform(-half[b]+.08,half[b]-.08)
   ang=rng.uniform(-math.pi,math.pi);d=np.zeros(3);d[a]=np.cos(ang);d[b]=np.sin(ang);d[axis]=sign*rng.uniform(.025,.2);length=rng.uniform(.035,.19);q=p+d*length;q[a]=np.clip(q[a],-half[a]+.02,half[a]-.02);q[b]=np.clip(q[b],-half[b]+.02,half[b]-.02);p[axis]+=sign*.025
   rgb=rng.uniform(.61,.95)*np.array([.62,.45,.21]) if k%4 else rng.uniform(.8,1.0)*np.array([.93,.77,.44]);fiber.tube(ctr+p,ctr+q,rng.uniform(.00125,.0025),3,rgb)
 # Two wraps along Z/Y rounded edges, pressed twine.
 for x in [-.47,.47]:
  points=[]
  for j in range(81):
   t=(j+.001)/80*math.tau;co=np.cos(t);si=np.sin(t)
   y=.348+(.346-.09)*np.sign(co)+.103*co;z=(.59-.09)*np.sign(si)+.103*si
   points.append([x,y,z])
  for a,b in zip(points,points[1:]):
   if np.linalg.norm(np.array(a)-b)>1e-5:twine.tube(a,b,.006,6 if lod==0 else 4,(.25,.15,.07))
 return [body,fiber,twine]
def pallet(lod):
 g=Geo();metal=Geo();n=[6,3,2][lod]
 for x in [-.43,0,.43]:
  for z in [-.29,0,.29]:g.rounded([x,.074,z],[.126,.106,.12],.006,n,(.79,.82,.78),seed=2,UVscale=2)
 for x in [-.43,0,.43]:g.rounded([x,.014,0],[.15,.028,.8],.004,n,(.73,.75,.70),UVscale=2);g.rounded([x,.133,0],[.15,.028,.8],.004,n,(.79,.80,.76),UVscale=2)
 for z in [-.34,-.17,0,.17,.34]:
  g.rounded([0,.161,z],[1.2,.028,.12],.004,n,(.87,.85,.79),seed=9,UVscale=2)
  if lod<2:
   for x in [-.43,0,.43]:
    for dz in [-.035,.035]:metal.tube([x,.174,z+dz],[x,.177,z+dz],.006,6,(.12,.13,.13))
 return [g,metal]
def export(name,lod):
 meshes={'sack':sack,'straw-bale':bale,'pallet':pallet}[name](lod);views=[];access=[];chunks=[];offset=0;images=[];textures=[]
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
 def photo(matname,dif,nor,rough):
  return {'name':matname,'doubleSided':True,'pbrMetallicRoughness':{'baseColorTexture':{'index':tex(dif)},'roughnessFactor':rough,'metallicFactor':0},'normalTexture':{'index':tex(nor),'scale':.62}}
 def plain(matname,rough=.83):
  return {'name':matname,'doubleSided':True,'pbrMetallicRoughness':{'roughnessFactor':rough,'metallicFactor':0}}
 if name=='sack':
  mat=photo('woven hessian',O/'hessian_230-diffuse.jpg',O/'hessian_230-nor_gl.jpg',.89);mats=[mat,dict(mat,name='stitched jute seam')]
 elif name=='straw-bale':
  mats=[photo('pressed dry reed fibre proxy',O/'reed_roof_03-diffuse.jpg',O/'reed_roof_03-nor_gl.jpg',.91),plain('individual dry straw stems'),plain('bale twine')]
 else:mats=[photo('wood pallet boards',wood/'diffuse.jpg',wood/'nor_gl.jpg',.79),plain('nails',.43)]
 ps=[];total=0
 for i,m in enumerate(meshes):
  if not m.p:continue
  p=np.array(m.p,dtype=np.float32);ix=np.array(m.i,dtype=np.uint32);tri=ix.reshape(-1,3);n=np.zeros_like(p);q=np.cross(p[tri[:,1]]-p[tri[:,0]],p[tri[:,2]]-p[tri[:,0]])
  for j in range(3):np.add.at(n,tri[:,j],q)
  n/=np.maximum(np.linalg.norm(n,axis=1)[:,None],1e-8);attrs={'POSITION':attr(p,'VEC3',5126,34962),'NORMAL':attr(n,'VEC3',5126,34962),'TEXCOORD_0':attr(m.uv,'VEC2',5126,34962),'COLOR_0':attr(m.c,'VEC4',5126,34962)};ps.append({'attributes':attrs,'indices':attr(ix,'SCALAR',5125,34963),'material':i});total+=len(ix)//3
 key=f'{name}-lod{lod}';doc={'asset':{'version':'2.0','generator':'Ely Farm original geometry; verified CC0 material maps'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':[{'name':key,'mesh':0}],'meshes':[{'name':key,'primitives':ps}],'materials':mats,'textures':textures,'images':images,'buffers':[{'byteLength':offset}],'bufferViews':views,'accessors':access};j=json.dumps(doc,separators=(',',':')).encode();j+=b' '*((-len(j))%4);b=b''.join(chunks);p=O/(key+'.glb');p.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(j)+8+len(b))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(b),b'BIN\0')+b)
 return {'asset':name,'file':p.name,'triangles':total,'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'source':'Original geometry and verified CC0 photographed materials; reed roof is a straw approximation, not a bale scan.'}
if __name__=="__main__":
 mp=O/'manifest.json';m=json.loads(mp.read_text(encoding='utf-8'));m['files']=[r for r in m['files'] if not r['file'].endswith('.glb')];m['files'] += [export(name,lod) for name in ['sack','straw-bale','pallet'] for lod in range(3)];mp.write_text(json.dumps(m,indent=2)+'\n',encoding='utf-8');print([(r['file'],r.get('triangles')) for r in m['files'] if 'triangles' in r])
