"""Original modern 2.65 m timber/linen sofa, shaped upholstery and seams.
Actual PBR scans from existing authorized CC0 photo assets, original geometry.
"""
from pathlib import Path
import numpy as np, json, struct, io, hashlib, math, sys
from PIL import Image
# Reuse the original native GLB writer from the model laboratory without
# importing/building any fish or other assets.
source=Path('tools/build-fish-a52.py').read_text(encoding='utf-8')
exec(source[source.index('class GLB:'):source.index('def profile(')])
OUT=Path('assets/source-sofa-a54');OUT.mkdir(exist_ok=True)
LOW='--low' in sys.argv
class DedupGLB(GLB):
 def __init__(self):super().__init__();self.texture_cache={}
 def tex(self,a):
  key=hashlib.sha256(np.asarray(a).tobytes()).hexdigest()
  if key not in self.texture_cache:self.texture_cache[key]=super().tex(a)
  return dict(self.texture_cache[key])
imgroot=Path('assets/source-house-a15/materials/rough_linen');woodroot=Path('assets/source-house-materials/brown_planks_08')
def tex(path,size=768):return np.array(Image.open(path).convert('RGB').resize((size,size),Image.Resampling.LANCZOS))
linen=tex(imgroot/'warm-linen.jpg');ln=tex(imgroot/'nor_gl.jpg');wood=tex(woodroot/'diffuse.jpg');wn=tex(woodroot/'nor_gl.jpg')
g=DedupGLB();fabric=g.material('Oat linen',(.48,.45,.39,1),.92,0.,linen,ln);olive=g.material('Sage woven cushions',(.19,.26,.14,1),.93,0.,linen,ln);neutral=g.material('Warm woven cushions',(.42,.34,.26,1),.94,0.,linen,ln);timber=g.material('Natural warm timber',(.49,.34,.22,1),.71,0.,wood,wn);seammat=g.material('Subtle stitched piping',(.28,.25,.21,1),.94);darkwood=g.material('Shaded end grain',(.32,.22,.13,1),.73,0.,wood,wn)
def sp(a,e):return np.sign(a)*np.abs(a)**e
def rx(a):return np.array([[1,0,0],[0,np.cos(a),-np.sin(a)],[0,np.sin(a),np.cos(a)]])
def rz(a):return np.array([[np.cos(a),-np.sin(a),0],[np.sin(a),np.cos(a),0],[0,0,1]])
shape_points={}
def mesh_projected(name,v,f,mat,rot,center,scale):
 # Face-dominant physical planar UVs; retain smooth original vertex normals.
 face=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]);norm=np.zeros_like(v)
 for k in range(3):np.add.at(norm,f[:,k],face)
 norm/=np.maximum(np.linalg.norm(norm,axis=1)[:,None],1e-10);local=(v-center)@rot;face_local=face@rot;axes=np.argmax(np.abs(face_local),axis=1);idx={};pv=[];pn=[];pu=[];pf=[]
 for tri,axis in zip(f,axes):
  ids=[];coords=[a for a in range(3) if a!=axis]
  for j in tri:
   key=(int(j),int(axis))
   if key not in idx:idx[key]=len(pv);pv.append(v[j]);pn.append(norm[j]);pu.append(local[j,coords]*scale)
   ids.append(idx[key])
  pf.append(ids)
 at={"POSITION":g.accessor(pv,"VEC3",34962),"NORMAL":g.accessor(pn,"VEC3",34962),"TEXCOORD_0":g.accessor(pu,"VEC2",34962)};mesh=len(g.d["meshes"]);g.d["meshes"].append({"name":name,"primitives":[{"attributes":at,"indices":g.accessor(np.array(pf).ravel(),"SCALAR",34963),"material":mat}]});node=len(g.d["nodes"]);g.d["nodes"].append({"name":name,"mesh":mesh});g.d["scenes"][0]["nodes"].append(node)
def shaped(name,center,size,exponent,mat,rotation=None,wrinkle=0.,seed=0):
 # Rounded superellipsoid with distributed soft upholstery bulges, enough
 # subdivisions to avoid flat faceting at hand/eye viewing distance.
 n,m=(16,32) if LOW else (28,56);half=np.array(size)*.5;rng=np.random.default_rng(seed);phases=rng.uniform(0,6.28,3);v=[];uv=[];f=[];rot=np.eye(3) if rotation is None else rotation
 for i in range(n+1):
  lat=-np.pi*.5+np.pi*i/n
  for j in range(m+1):
   lon=2*np.pi*j/m;xyz=np.array([sp(np.cos(lat),exponent)*sp(np.cos(lon),exponent),sp(np.sin(lat),exponent),sp(np.cos(lat),exponent)*sp(np.sin(lon),exponent)])
   # 1-3mm fabric folds; leave seams and wood geometrically clean.
   ripple=wrinkle*(.48*np.sin(8*lon+phases[0])+.32*np.sin(15*lon+3*lat+phases[1])+.20*np.sin(19*lat+phases[2]))*(np.cos(lat)**2)
   v.append(rot@(xyz*half+xyz*ripple)+np.array(center));uv.append([j/m*max(1.,size[0]/.27),i/n*max(1.,(size[1]+size[2])/.27)])
 for i in range(n):
  for j in range(m):
   a=i*(m+1)+j;b=a+m+1;f.extend([[a,a+1,b],[a+1,b+1,b]])
 # Repair winding from parametric coordinate convention using signed volume.
 v=np.asarray(v);f=np.asarray(f);vol=np.sum(np.einsum('ij,ij->i',v[f[:,0]]-center,np.cross(v[f[:,1]]-center,v[f[:,2]]-center)))
 if vol<0:f=f[:,::-1]
 mesh_projected(name,v,f,mat,rot,np.asarray(center),3.4 if mat in [fabric,olive,neutral] else .95)
 shape_points[name]=(v.reshape(n+1,m+1,3),np.asarray(center))
def seam_reference(name,source,plane):
 grid,center=shape_points[source]
 if plane=="xz":pts=grid[grid.shape[0]//2,:-1]
 else:pts=np.concatenate([grid[:,0],grid[-2:0:-1,grid.shape[1]//2]],axis=0)
 v=[];f=[];uv=[];k=7;r=.0021;n=len(pts)
 for i in range(n+1):
  p=pts[i%n];t=pts[(i+1)%n]-pts[(i-1)%n];t/=max(np.linalg.norm(t),1e-10);rad=p-center;rad-=t*np.dot(rad,t);rad/=max(np.linalg.norm(rad),1e-10);other=np.cross(t,rad)
  for j in range(k+1):
   a=j/k*2*np.pi;v.append(p+r*(rad*np.cos(a)+other*np.sin(a)));uv.append([i/n,j/k])
 for i in range(n):
  for j in range(k):
   a=i*(k+1)+j;b=a+k+1;f.extend([[a,b,a+1],[a+1,b,b+1]])
 g.mesh(name,v,f,seammat,uv)
def seam(name,center,width,depth,plane,rot,mat=seammat):
 n,k=(48,5) if LOW else (96,6);v=[];f=[];uv=[];r=.0031;rot=np.eye(3) if rot is None else rot
 for i in range(n+1):
  u=i/n*2*np.pi;x=width*.5*sp(np.cos(u),.24);z=depth*.5*sp(np.sin(u),.24);p=np.array([x,0,z] if plane=='xz' else [x,z,0]);ring=np.array([np.cos(u),0,np.sin(u)] if plane=='xz' else [np.cos(u),np.sin(u),0]);vertical=np.array([0,1,0] if plane=='xz' else [0,0,1]);
  for j in range(k+1):
   a=j/k*2*np.pi;v.append(rot@(p+r*(ring*np.cos(a)+vertical*np.sin(a)))+center);uv.append([i/n,j/k])
 for i in range(n):
  for j in range(k):
   a=i*(k+1)+j;b=a+k+1;f.extend([[a,b,a+1],[a+1,b,b+1]])
 g.mesh(name,v,f,mat,uv)
# Solid wood supporting frame. Articulated rail joins, separate legs and armrests.
shaped('Front timber apron',[0,.255,.28],[2.54,.14,.105],.15,timber);shaped('Rear timber apron',[0,.255,-.28],[2.54,.14,.105],.15,timber)
for side in [-1,1]:
 shaped('Side frame '+str(side),[side*1.22,.262,0],[.105,.135,.66],.19,timber)
 for z in [-.29,.29]:
  shaped('Taper leg '+str(side)+str(z),[side*1.18,.127,z],[.09,.255,.095],.22,timber,rz(side*-.075))
  shaped('Felt floor pad '+str(side)+str(z),[side*1.19,.008,z],[.08,.014,.082],.20,darkwood)
 shaped('Arm uprights rear '+str(side),[side*1.22,.48,-.26],[.074,.47,.085],.17,timber)
 shaped('Arm uprights front '+str(side),[side*1.22,.44,.25],[.074,.38,.085],.17,timber)
 shaped('Continuous rounded arm '+str(side),[side*1.22,.655,-.007],[.15,.095,.72],.22,timber)
 shaped('Soft padded arm '+str(side),[side*1.135,.54,-.02],[.12,.22,.59],.33,fabric,wrinkle=.0015,seed=3+side)
# Underseat foundation and individual thick cushion shapes; not flat blocks.
shaped('Upholstered foundation',[0,.343,.02],[2.32,.17,.67],.25,fabric,wrinkle=.001)
for j,x in enumerate([-.76,0.,.76]):
 seat_rot=rx(.025*(j-1));shaped('Seat cushion '+str(j),[x,.445,.082],[.748,.185,.568 ],.43,fabric,seat_rot,.0035,20+j)
 seam_reference('Seat cushion perimeter seam '+str(j),'Seat cushion '+str(j),'xz')
 back_rot=rx(-.16+.018*(j-1));back_center=np.array([x,.695,-.23]);shaped('Back cushion '+str(j),back_center,[.74,.425,.198 ],.45,fabric,back_rot,.0037,50+j)
 seam_reference('Back cushion perimeter seam '+str(j),'Back cushion '+str(j),'xy')
shaped('Timber back spine',[0,.630,-.337],[2.48,.10,.085],.2,timber)
for j,(x,y,z,ang,mat) in enumerate([(-.91,.66,-.045,-.22,olive),(.88,.67,-.045,.23,neutral)]):
 rot=rz(ang)@rx(-.21);center=np.array([x,y,z]);shaped('Scatter pillow '+str(j),center,[.43,.42,.15 ],.49,mat,rot,.0048,80+j);seam_reference('Pillow subtle piping '+str(j),'Scatter pillow '+str(j),'xy')
# GLB native renderer validates full meter-scale asset. Geometry remains original.
f=OUT/('modern-timber-linen-sofa-lod1.glb' if LOW else 'modern-timber-linen-sofa.glb');h=g.save(f)
manifest={'file':f.name,'sha256':h,'bytes':f.stat().st_size,'nominal_dimensions_m':[2.59,.91,.82],'coordinate_system':'+Z front, Y up, meter scale','license':'Original ELY Farm geometric model, CC0 source PBR materials','sources':[{'path':'rough_linen/warm-linen.jpg and nor_gl.jpg','source':'https://polyhaven.com/a/rough_linen'},{'path':'brown_planks_08/diffuse.jpg and nor_gl.jpg','source':'https://polyhaven.com/a/brown_planks_08'}],'visual_status':'pending native independent multi-angle review'}
mp=OUT/'manifest.json'
if LOW:
 original=json.loads(mp.read_text());original['lod_file']=f.name;original['lod_sha256']=h;original['lod_bytes']=f.stat().st_size;manifest=original
mp.write_text(json.dumps(manifest,indent=2)+'\n',encoding='utf-8');print('A54_SOFA_SOURCE',f.stat().st_size,h)
