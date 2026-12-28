"""A94 actual source eyeball-vs-skin mask geometric closure fit. Posed GLB
triangle depth test, not native rendered image or fake blink texture."""
from pathlib import Path
src=Path(__file__).with_name('analyze-avatar-a94-lids.py');exec(compile(src.read_text().split('report={}')[0],str(src),'exec'))
# At each side, project current posed eye geometry and skin onto the plane
# facing the character, then measure actual visible eye fraction by depth.
from scipy.ndimage import binary_erosion

def depth_grid(vertices,faces,x,y):
 tri=vertices[faces];lo=np.min(tri,1);hi=np.max(tri,1);mask=(lo[:,0]<x.max())&(hi[:,0]>x.min())&(lo[:,1]<y.max())&(hi[:,1]>y.min());tri=tri[mask]
 depth=np.full(x.shape,np.inf);X=x.ravel();Y=y.ravel();z=depth.ravel()
 for t in tri:
  a,b,c=t;v=b-a;w=c-a;det=v[0]*w[1]-v[1]*w[0]
  if abs(det)<1e-10:continue
  u=((X-a[0])*w[1]-(Y-a[1])*w[0])/det;k=(v[0]*(Y-a[1])-v[1]*(X-a[0]))/det;m=(u>=0)&(k>=0)&(u+k<=1);z[m]=np.minimum(z[m],a[2]+v[2]*u[m]+w[2]*k[m])
 return depth
report={};eye_tri=ac(eye_prim['indices']).reshape(-1,3)
for side in ('L','R'):
 eye=G[ids['eye.'+side]][:3,3];upper=ids['orbicularis03.'+side];lower=ids['orbicularis04.'+side];grid_x,grid_y=np.meshgrid(np.linspace(eye[0]-.022,eye[0]+.022,75),np.linspace(eye[1]-.019,eye[1]+.019,65))
 dep_eye=depth_grid(ep,eye_tri,grid_x,grid_y);valid=np.isfinite(dep_eye)
 # Restrict skin triangles to source face region, excluding back head and
 # mouth; same full geometry for every sweep, actual weighted points.
 st=tri[(world[tri].mean(1)[:,0]>eye[0]-.04)&(world[tri].mean(1)[:,0]<eye[0]+.04)&(world[tri].mean(1)[:,1]>eye[1]-.05)&(world[tri].mean(1)[:,1]<eye[1]+.05)&(world[tri].mean(1)[:,2]<eye[2]-.004)]
 def mask(ud,ld):
  pose=idle.copy();pose[upper,:3,:3]=idle[upper,:3,:3]@R.from_rotvec(np.deg2rad(ud)*np.array([0,0,1])).as_matrix();pose[lower,:3,:3]=idle[lower,:3,:3]@R.from_rotvec(np.deg2rad(ld)*np.array([0,0,1])).as_matrix();pt=pose_points(pose);dep=depth_grid(pt,st,grid_x,grid_y);return valid&(dep_eye<dep-.00025)
 base_mask=mask(0,0);n0=int(base_mask.sum());rows=[]
 for ud in [-40,-30,-23,-16,-8,0,8,16,23,30,40]:
  for ld in [-18,-10,0,10,18]:
   m=mask(ud,ld);cnt=int(m.sum());new=int((m&~base_mask).sum());rows.append({'upper_deg':ud,'lower_deg':ld,'pixels':cnt,'new_eye_pixels':new,'open_fraction':cnt/max(n0,1)})
 rows.sort(key=lambda a:(a['pixels']+1.5*a['new_eye_pixels'],abs(a['upper_deg'])+abs(a['lower_deg'])));report[side]={'actual_source_open_eye_pixels':n0,'grid_shape':list(base_mask.shape),'top_candidates':rows[:12]};print(side,report[side])
(root/'qa/quality/M6/avatar-a94/source-blink-fit.json').write_text(json.dumps(report,indent=2))
