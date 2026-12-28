"""Measure actual source-authored blink morph geometric eye visibility before
native review; same original A80 rig/eye shape, no fabricated image."""
from pathlib import Path
import sys
tag="detail" if "--stable-detail" in sys.argv else "eco"
src=Path(__file__).with_name("analyze-avatar-a94-lids.py")
code=src.read_text().split("report={}")[0].replace("native/assets/avatar-a80-v3/farmer-a80-cornea-iris-eco.glb",f"native/assets/avatar-a94-stable/farmer-a28-blink-{tag}.glb")
exec(compile(code,str(src),"exec"))
fit=Path(__file__).with_name("fit-avatar-a94-blink.py")
exec("def depth_grid"+fit.read_text().split("def depth_grid")[1].split("report={}")[0])
sk=np.array([G[i] for i in joints])@ib
deltas=[ac(t["POSITION"]) for t in skin["targets"]]
def pose_morph(q):
 v=pos+q*(deltas[0]+deltas[1]);return np.sum(np.einsum("vkij,vj->vki",sk[j],np.c_[v,np.ones(len(v))])*w[:,:,None],axis=1)[:,:3]
eye_tri=ac(eye_prim["indices"]).reshape(-1,3)
proof={}
for side in ["L","R"]:
 center=G[ids["eye."+side]][:3,3]
 grid_x,grid_y=np.meshgrid(np.linspace(center[0]-.025,center[0]+.025,121),np.linspace(center[1]-.020,center[1]+.020,101))
 dep_eye=depth_grid(ep,eye_tri,grid_x,grid_y)
 st=tri[(np.abs(world[tri].mean(1)[:,0]-center[0])<.044)&(np.abs(world[tri].mean(1)[:,1]-center[1])<.05)&(world[tri].mean(1)[:,2]<center[2]-.004)]
 results=[]
 for q in [0.,.25,.50,.75,1.]:
  posed=pose_morph(q);dep=depth_grid(posed,st,grid_x,grid_y);mask=np.isfinite(dep_eye)&(dep_eye<dep-.00025)
  n=int(mask.sum());results.append({"authored_weight":q,"actual_visible_eye_samples":n});print(side,q,n)
 proof[side]={"actual_source_aperture_samples":results[0]["actual_visible_eye_samples"],"actual_morph":results}
out=root/"qa/quality/M1/avatar-a94-stable";out.mkdir(parents=True,exist_ok=True);(out/f"actual-aperture-proof-{tag}.json").write_text(json.dumps(proof,indent=2))
