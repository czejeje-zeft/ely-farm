#!/usr/bin/env python3
"""Analytical source geometry only, not native gameplay/raster acceptance."""
import argparse,hashlib,json,struct,zipfile,numpy as np
p=argparse.ArgumentParser();p.add_argument("--source",required=True);p.add_argument("--out",required=True);args=p.parse_args()
if args.source.endswith(".zip"):
 with zipfile.ZipFile(args.source) as z:b=z.read(next(n for n in z.namelist() if n.endswith("Rocketbox.glb")))
else:b=open(args.source,"rb").read()
sha=hashlib.sha256(b).hexdigest();assert sha in ("81c73ad1c31d6e7919d1f70dcd9dd99504bd9fbf6858e7b375d39d0f8d137c9b","2c9636da7c121f7599600605861984230f5017db053fe144f8a556270d268ce2","dbfeb939f2fe0a781015eba1f093d8f778b860790bbcab05e523d6063e1ff6aa")
l,t=struct.unpack_from("<II",b,12);j=json.loads(b[20:20+l]);l2,t2=struct.unpack_from("<II",b,20+l);buf=b[28+l:28+l+l2]
dt={5120:"i1",5121:"u1",5122:"<i2",5123:"<u2",5125:"<u4",5126:"<f4"};nc={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4,"MAT4":16}
def acc(n):
 a=j["accessors"][n];dim=nc[a["type"]];d=np.dtype(dt[a["componentType"]]);x=np.zeros((a["count"],dim),dtype=d)
 if "bufferView" in a:
  v=j["bufferViews"][a["bufferView"]];off=v.get("byteOffset",0)+a.get("byteOffset",0);x=np.ndarray(x.shape,dtype=d,buffer=buf,offset=off,strides=(v.get("byteStride",dim*d.itemsize),d.itemsize)).copy()
 if "sparse" in a:
  s=a["sparse"];i=s["indices"];v=j["bufferViews"][i["bufferView"]];idx=np.frombuffer(buf,dt[i["componentType"]],s["count"],v.get("byteOffset",0)+i.get("byteOffset",0));v=j["bufferViews"][s["values"]["bufferView"]];x[idx]=np.frombuffer(buf,d,s["count"]*dim,v.get("byteOffset",0)+s["values"].get("byteOffset",0)).reshape(-1,dim)
 return x
mesh=j["meshes"][0];names=mesh["extras"]["targetNames"];assert len(names)==175
source_morphs=["AU_45_Blink","AU_64_EyesDown"]
head=mesh["primitives"][1];xyz=acc(head["attributes"]["POSITION"]);tri=acc(head["indices"]).reshape(-1,3)
js=acc(head["attributes"]["JOINTS_0"]);w=acc(head["attributes"]["WEIGHTS_0"])
ids=[i for i,x in enumerate(j["skins"][0]["joints"]) if j["nodes"][x]["name"] in ("Bip01 LEye","Bip01 REye")]
eyev=(w*np.isin(js,ids)).sum(1)>.5;eye=eyev[tri].all(1)
assert len(ids)==2 and eyev.sum()==146 and eye.sum()==252
deltas={};other=[]
for name in source_morphs:
 for primitive in mesh["primitives"]:
  v=acc(primitive["targets"][names.index(name)]["POSITION"])
  if primitive is not head:
   nr=acc(primitive["targets"][names.index(name)]["NORMAL"])
   max_normal=float(np.max(np.linalg.norm(nr,axis=1)))
   assert np.max(np.abs(v))==0 and max_normal<=2e-7,(name,primitive["material"],max_normal)
   other.append({"name":name,"material":primitive["material"],"max_position_delta_m":float(np.max(np.abs(v))),"max_normal_delta":max_normal})
  else:deltas[name]=v
blink=deltas["AU_45_Blink"];assert not np.any(blink[eyev])
W,H=430,320
def raster(v,angle=0,pitch=0):
 q=v-np.array([0,1.686,.105]);ang=np.deg2rad(angle);pit=np.deg2rad(pitch)
 r=np.array([[np.cos(ang),0,-np.sin(ang)],[0,1,0],[np.sin(ang),0,np.cos(ang)]])
 rp=np.array([[1,0,0],[0,np.cos(pit),-np.sin(pit)],[0,np.sin(pit),np.cos(pit)]])
 v=q@r.T@rp.T;xx=(v[:,0]+.075)/.15*W;yy=(v[:,1]+.05)/.1*H;zz=v[:,2]
 dep=np.full((H,W),-999.);own=np.full((H,W),-1,np.int8)
 for i,t in enumerate(tri):
  xs,ys,z=xx[t],yy[t],zz[t];x0=max(0,int(np.floor(xs.min())));x1=min(W,int(np.ceil(xs.max())));y0=max(0,int(np.floor(ys.min())));y1=min(H,int(np.ceil(ys.max())))
  if x0>=x1 or y0>=y1:continue
  X,Y=np.meshgrid(np.arange(x0,x1)+.5,np.arange(y0,y1)+.5);d=(ys[1]-ys[2])*(xs[0]-xs[2])+(xs[2]-xs[1])*(ys[0]-ys[2])
  if abs(d)<1e-10:continue
  a=((ys[1]-ys[2])*(X-xs[2])+(xs[2]-xs[1])*(Y-ys[2]))/d;b=((ys[2]-ys[0])*(X-xs[2])+(xs[0]-xs[2])*(Y-ys[2]))/d;c=1-a-b;z2=a*z[0]+b*z[1]+c*z[2];ok=(a>=0)&(b>=0)&(c>=0)&(z2>dep[y0:y1,x0:x1]);dep[y0:y1,x0:x1][ok]=z2[ok];own[y0:y1,x0:x1][ok]=eye[i]
 return int((own==1).sum())
poses=[]
for a,p in [(0,0),(25,0),(-25,0),(0,10),(0,-10),(25,10),(-25,-10)]:
 counts=[raster(xyz+blink*f,a,p) for f in [0,.25,.5,.75,1.]]
 look=raster(xyz+.105*deltas["AU_64_EyesDown"],a,p)
 assert counts[0]>1000 and counts[-1]==0 and all(x>=y for x,y in zip(counts,counts[1:])) and look>=.85*counts[0]
 poses.append({"yaw_deg":a,"pitch_deg":p,"eye_visible_counts":counts,"gaze_down_0105_visible":look})
gaze=[]
for name,weight in [("AU_64_EyesDown",.105)]:
 for i in ids:
  mask=(w*(js==i)).sum(1)>.5;A=xyz[mask];B=A+deltas[name][mask]*weight;am=A-A.mean(0);bm=B-B.mean(0);U,S,Vt=np.linalg.svd(am.T@bm);R=U@Vt
  if np.linalg.det(R)<0:U[:,-1]*=-1;R=U@Vt
  deg=np.rad2deg(np.arccos(np.clip((np.trace(R)-1)/2,-1,1)));err=np.linalg.norm(am@R-bm,axis=1)
  assert 2.8<deg<3.4 and err.max()<.0003
  gaze.append({"name":name,"weight":weight,"eye_joint":i,"rigid_rotation_deg":float(deg),"max_rigid_residual_mm":float(err.max()*1000)})
result={"source_sha256":sha,"authored_morph_count":len(names),"eyeball_triangles":int(eye.sum()),"eyeball_vertices":int(eyev.sum()),"head_only_exact":True,"nonhead_morphs":other,"blink_eye_position_unchanged":True,"blink_affected_vertices":int(np.count_nonzero(np.linalg.norm(blink,axis=1)>1e-6)),"blink_max_mm":float(np.linalg.norm(blink,axis=1).max()*1000),"analytical_eye_coverage_seven_views":poses,"gaze_rigid_fit":gaze,"native_visual_acceptance":False,"production_install":False}
open(args.out,"w").write(json.dumps(result,indent=2)+"\n")
print("R32_SOURCE_OCULAR_GEOMETRY_PASS",json.dumps(result))
