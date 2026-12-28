"""A79 isolated original-source hand grip study. Fits actual A28 finger bones to
a measured watering-can strap, validates against skin vertices and source
handle geometry. No rig or tool source replaced. This is not contact physics.
"""
from pathlib import Path
import json, struct, hashlib
import numpy as np
from scipy.spatial.transform import Rotation as Rot, Slerp
from scipy.optimize import least_squares, minimize
from scipy.spatial import cKDTree

ROOT = Path(__file__).resolve().parents[1]
HUMAN = ROOT / 'assets/source-human-a28/farmer-a28-eco.glb'
CAN = ROOT / 'assets/source-tools-a13/watering_can_metal_01-mid.glb'
OUT = ROOT / 'qa/quality/M1/grip-a79'
OUT.mkdir(parents=True, exist_ok=True)

def read_glb(path):
    raw=path.read_bytes();n=struct.unpack_from('<I',raw,12)[0]
    return json.loads(raw[20:20+n]),raw[28+n:]

def access(doc,buf,i):
    a=doc['accessors'][i];v=doc['bufferViews'][a['bufferView']]
    dt=np.dtype({5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']])
    c={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
    return np.ndarray((a['count'],c),dtype=dt,buffer=buf,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',c*dt.itemsize),dt.itemsize)).copy()

def tr(node):
    m=np.eye(4)
    m[:3,:3]=Rot.from_quat(node.get('rotation',[0,0,0,1])).as_matrix()
    m[:3,3]=node.get('translation',[0,0,0])
    return m

def global_poses(loc,parents):
    out={}
    def get(i):
        if i not in out:
            out[i]=get(parents[i])@loc[i] if i in parents else loc[i]
        return out[i]
    for i in loc:get(i)
    return out

d,b=read_glb(HUMAN);nodes=d['nodes'];ids={n['name']:i for i,n in enumerate(nodes)};parent={c:i for i,n in enumerate(nodes) for c in n.get('children',[])}
wrist=ids['wrist.R'];rest={i:tr(n) for i,n in enumerate(nodes)}
rest_g=global_poses(rest,parent);invw=np.linalg.inv(rest_g[wrist])
idle={i:m.copy() for i,m in rest.items()}
for ch in next(a for a in d['animations'] if a['name']=='Idle')['channels']:
    a=next(x for x in d['animations'] if x['name']=='Idle')['samplers'][ch['sampler']]
    i=ch['target']['node'];kind=ch['target']['path'];ts=access(d,b,a['input']).ravel();v=access(d,b,a['output'])
    if kind=='rotation':idle[i][:3,:3]=Slerp(ts,Rot.from_quat(v))([.16])[0].as_matrix()
    elif kind=='translation':idle[i][:3,3]=[np.interp(.16,ts,v[:,j]) for j in range(3)]
idle_g=global_poses(idle,parent);wi=np.linalg.inv(idle_g[wrist])
joints=d['skins'][0]['joints'];ib=access(d,b,d['skins'][0]['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
skin=next(p for p in d['meshes'][0]['primitives'] if d['materials'][p['material']]['name'].startswith('Human skin'))
attrs=skin['attributes'];v=access(d,b,attrs['POSITION']);nor=access(d,b,attrs['NORMAL']);js=access(d,b,attrs['JOINTS_0']);weights=access(d,b,attrs['WEIGHTS_0'])
domin=js[np.arange(len(js)),weights.argmax(1)]
jn=[nodes[i]['name'] for i in joints];dn=np.array([jn[i] for i in domin]);keep=np.array([x.endswith('.R') and (x.startswith('finger') or x.startswith('metacarpal') or x=='wrist.R') for x in dn])
hv=np.c_[v,np.ones(len(v))][keep];hand_js=js[keep];hand_w=weights[keep];dn=dn[keep]
# Right-hand actual rest skeleton transforms in wrist coordinates.
base_local={}; axes={};segments={};finger_indices={}
for digit in range(2,6):
    idx=[ids[f'finger{digit}-{i}.R'] for i in range(1,4)];finger_indices[digit]=idx
    g=[invw@rest_g[i] for i in idx]
    direction=g[0][:3,1];axis=np.cross(direction,[0,0,1]);axis/=np.linalg.norm(axis);axes[digit]=axis
    # Last phalanx length inferred from source weighted vertex distribution.
    q=(np.c_[v,np.ones(len(v))]@np.linalg.inv(rest_g[idx[-1]]).T)[:,:3]
    mask=np.array([x==f'finger{digit}-3.R' for x in [jn[i] for i in domin]])
    tip=float(np.quantile(q[mask,1],.89))
    segments[digit]=max(.012,min(.028,tip))
    base_local[digit]=invw@rest_g[parent[idx[0]]]

def chain(digit,angles):
    parent_pose=base_local[digit].copy();poses=[];ql={}
    for i,ang in zip(finger_indices[digit],angles):
        local=rest[i].copy();axis=parent_pose[:3,:3].T@axes[digit]
        local[:3,:3]=Rot.from_rotvec(axis*np.deg2rad(ang)).as_matrix()@local[:3,:3]
        ql[i]=local
        parent_pose=parent_pose@local;poses.append(parent_pose)
    tip=poses[-1][:3,3]+poses[-1][:3,1]*segments[digit]
    pts=np.array([p[:3,3] for p in poses]+[tip])
    return pts, ql

def distances(pts,c):
    a=pts[:-1,1:]-c;b=pts[1:,1:]-c;ab=b-a
    t=np.clip(-np.sum(a*ab,axis=1)/np.sum(ab*ab,axis=1),0,1)
    return np.linalg.norm(a+ab*t[:,None],axis=1)

# Actual strap is vertically elongated, ~12.6 mm wide and 1.8 mm thick at
# y=.087, with curved centerline. In wrist frame its narrow thickness lies
# along longitudinal y; width lies toward the palm normal z; axis is wrist x.
# Centerline from the actual source mesh near this anchor (not a fake cylinder).
cd,cb=read_glb(CAN);verts=np.concatenate([access(cd,cb,p['attributes']['POSITION']) for p in cd['meshes'][0]['primitives']])
handle=verts[(np.abs(verts[:,0])<.014)&(verts[:,2]<-.13)&(verts[:,1]>.03)&(verts[:,1]<.145)]
anchor=np.array([-.0006,.087,-.1730])
tool_basis=np.array([[0.,1.,0.],[0.,0.,1.],[1.,0.,0.]])
# Search a stable anatomical grasp around a virtual conservative tube, then
# check the actual curved strap point cloud and deformed skin below.
radii={2:np.array([.0075,.0067,.0065]),3:np.array([.0080,.0073,.0067]),4:np.array([.0074,.0066,.0063]),5:np.array([.0062,.0055,.0052])}
# Fit the actual curved strap's centerline in the source Y/Z plane.
fit_curve=np.polyfit(handle[:,1],handle[:,2],3)
def curved_center(x,center):
    ty=np.asarray(x)-center[0]+anchor[1]
    return center[1]+np.polyval(fit_curve,np.clip(ty,.03,.14))-anchor[2]
def strap_clearance(pts,center):
    # Segment samples use the measured noncylindrical flattened strap,
    # not a straight circular proxy. Direction-dependent section radius.
    a=pts[:-1];b=pts[1:];t=np.linspace(0,1,12)[None,:,None]
    sample=a[:,None,:]+(b-a)[:,None,:]*t
    dy=sample[:,:,1]-curved_center(sample[:,:,0],center)
    dz=sample[:,:,2]-center[2]
    dist=np.sqrt(dy*dy+dz*dz)+1e-8
    section=np.sqrt((.0012*dy/dist)**2+(.0065*dz/dist)**2)
    return np.min(dist-section,axis=1)

x0=np.array([-.020,.100,.024]+[58.,80.]*4)
lo=np.array([-.035,.080,.005]+[5.,20.]*4);hi=np.array([-.008,.125,.043]+[95.,105.]*4)
def flex(x,digit):
    mcp,pip=x[3+(digit-2)*2:5+(digit-2)*2]
    return np.array([mcp,pip,.62*pip+4.])
def residual(x):
    center=x[:3];values=[]
    for digit in range(2,6):
        a=flex(x,digit)
        pts,_=chain(digit,a)
        dist=strap_clearance(pts,center);target=radii[digit]
        values.extend((dist-target)*100)
        values.extend(np.minimum(dist-target,0)*250)
        end=pts[-1,1:]-np.array([curved_center(pts[-1,0],center),center[2]])
        target_tip=np.array([-.010,-.006])
        values.extend((end-target_tip)*28)
        values.extend((a-np.array([62,76,51]))*.0015)
    values.extend((center-np.array([-.022,.1,.024]))*12)
    return np.asarray(values)
fit=least_squares(residual,x0,bounds=(lo,hi),max_nfev=130,ftol=1e-8,xtol=1e-8)
center=fit.x[:3]
rotations={};report=[]
for digit in range(1,6):
    if digit==1:
        for i in range(1,4):
            node=ids[f'finger1-{i}.R'];rotations[node]=idle[node]
        continue
    angles=flex(fit.x,digit);pts,ql=chain(digit,angles)
    rotations.update(ql);report.append({'digit':digit,'angles_deg':angles.tolist(),'centerline_clearance_to_strip_m':strap_clearance(pts,center).tolist(),'tip_wrist_m':pts[-1].tolist()})
# Evaluate deformed actual hand skin in wrist frame from same source weights.
posed={i:m.copy() for i,m in idle.items()};posed.update(rotations)
pg=global_poses(posed,parent);mi=np.linalg.inv(pg[wrist])
trans=np.array([pg[i] for i in joints])@ib
skin_pts=np.sum(np.einsum('vkij,vj->vki',trans[hand_js],hv)*hand_w[:,:,None],axis=1)@mi.T
skin_pts=skin_pts[:,:3]
handle_pts=(handle-anchor)@tool_basis.T+center
tree=cKDTree(handle_pts);dist,_=tree.query(skin_pts)
mesh_contact=[]
for digit in range(1,6):
    mask=np.array([x.startswith(f'finger{digit}-') and x.endswith('.R') for x in dn])
    dd=dist[mask]
    mesh_contact.append({'digit':digit,'surface_sample_count':int(mask.sum()),'actual_nearest_handle_vertex_m':float(dd.min()),'sample_count_within_3mm':int((dd<.003).sum())})
# Approximate interior of the measured narrow strap, evaluated on original
# skinned vertices plus hand triangle centroids/edge samples. This is not an
# exact watertight collision solver, but rejects obvious grip-through-skin.
hand_tri=access(d,b,skin['indices']).ravel().reshape(-1,3)
hand_tri=hand_tri[np.all(keep[hand_tri],axis=1)]
remap=np.full(len(v),-1,dtype=int);remap[np.where(keep)[0]]=np.arange(keep.sum());hand_tri=remap[hand_tri]
def penetration(points,basis,cent,grip_anchor):
    tri=points[hand_tri]
    samples=np.concatenate([points,tri.mean(1),.5*(tri[:,0]+tri[:,1]),.5*(tri[:,1]+tri[:,2]),.5*(tri[:,0]+tri[:,2])])
    local=(samples-cent)@basis+grip_anchor
    ty=local[:,1];z0=np.polyval(fit_curve,np.clip(ty,.03,.14))
    # Source stripe approx x width 12.6 mm, z thickness around 1.8 mm.
    inside=(ty>.045)&(ty<.130)&(np.abs(local[:,0]+.0006)<.0056)&(np.abs(local[:,2]-z0)<.00065)
    return {'inside_approx_strap_sample_count':int(inside.sum()),'total_hand_mesh_samples':len(samples)}
baseline_trans=np.array([idle_g[i] for i in joints])@ib
baseline_skin=np.sum(np.einsum('vkij,vj->vki',baseline_trans[hand_js],hv)*hand_w[:,:,None],axis=1)@wi.T
baseline_skin=baseline_skin[:,:3]
baseline_basis=idle_g[wrist][:3,:3].T@Rot.from_euler('y',np.pi).as_matrix()
baseline_center=np.array([0.,.065,0.]);baseline_anchor=np.array([0.,.087,-.164])
baseline_handle=(handle-baseline_anchor)@baseline_basis.T+baseline_center
btree=cKDTree(baseline_handle)
b_dist,_=btree.query(baseline_skin)
baseline_contact=[]
for digit in range(1,6):
    mask=np.array([x.startswith(f'finger{digit}-') and x.endswith('.R') for x in dn]);dd=b_dist[mask]
    baseline_contact.append({'digit':digit,'actual_nearest_handle_vertex_m':float(dd.min()),'sample_count_within_3mm':int((dd<.003).sum())})
baseline_pen=penetration(baseline_skin,baseline_basis,baseline_center,baseline_anchor)
candidate_pen=penetration(skin_pts,tool_basis,center,anchor)
# Refine the actual deformed skin against the real narrow strap. Initial
# analytical fit gave contact on every digit but 160 approximate intrusion
# samples; that result is rejected. Optimize both pose and handle center with
# a positive clearance margin, using skin vertices and triangle centroids.
def sample_mesh(points):
    tri=points[hand_tri]
    return np.concatenate([points,tri.mean(1),.5*(tri[:,0]+tri[:,1]),.5*(tri[:,1]+tri[:,2]),.5*(tri[:,0]+tri[:,2])])
base_skin_matrices=np.array([wi@idle_g[i] for i in joints])@ib
handle_surface=[handle]
for pr in cd['meshes'][0]['primitives']:
    vv=access(cd,cb,pr['attributes']['POSITION'])
    tri=access(cd,cb,pr['indices']).ravel().reshape(-1,3)
    valid=(np.abs(vv[:,0])<.014)&(vv[:,2]<-.13)&(vv[:,1]>.03)&(vv[:,1]<.145)
    tri=vv[tri[np.all(valid[tri],axis=1)]]
    if len(tri):
        samples=[]
        for i in range(6):
            for j in range(6-i):
                u=i/5.;v0=j/5.;samples.append(tri[:,0]*(1-u-v0)+tri[:,1]*u+tri[:,2]*v0)
        handle_surface.append(np.concatenate(samples))
handle_surface=np.concatenate(handle_surface)
surface_tree=cKDTree((handle_surface-anchor)@tool_basis.T)
thumb_nodes=[ids[f'finger1-{i}.R'] for i in range(1,4)]
thumb_parent=wi@idle_g[parent[thumb_nodes[0]]]
def thumb_chain(angles):
    P=thumb_parent.copy(); result={}
    for i,node in enumerate(thumb_nodes):
        m=idle[node].copy()
        if i==0:
            ax=P[:3,:3].T@np.array([1.,0,0]);az=P[:3,:3].T@np.array([0.,0,1.])
            m[:3,:3]=Rot.from_rotvec(az*np.deg2rad(angles[1])).as_matrix()@Rot.from_rotvec(ax*np.deg2rad(angles[0])).as_matrix()@m[:3,:3]
        else:
            ax=P[:3,:3].T@np.array([1.,0,0])
            m[:3,:3]=Rot.from_rotvec(ax*np.deg2rad(angles[i+1])).as_matrix()@m[:3,:3]
        P=P@m;result[node]=(m,P.copy())
    return result
joint_slot={i:j for j,i in enumerate(joints)}
# Finger chain global wrist transforms can be obtained directly without
# reevaluating all 163 bones each objective iteration.
def evaluate_skin(x):
    mats=base_skin_matrices.copy()
    rots={}
    if len(x)>11:
        for node,(m,P) in thumb_chain(x[11:]).items():
            mats[joint_slot[node]]=P@ib[joint_slot[node]]
            rots[node]=m
    for digit in range(2,6):
        angles=flex(x,digit);_,ql=chain(digit,angles);P=base_local[digit].copy()
        for node in finger_indices[digit]:
            P=P@ql[node]
            mats[joint_slot[node]]=P@ib[joint_slot[node]]
            rots[node]=ql[node]
    points=np.sum(np.einsum('vkij,vj->vki',mats[hand_js],hv)*hand_w[:,:,None],axis=1)[:,:3]
    return points,rots
def strap_sdf(points,cent):
    local=(points-cent)@tool_basis+anchor;ty=local[:,1];z0=np.polyval(fit_curve,np.clip(ty,.03,.14))
    # Safe thickness slightly exceeds measured nominal strip. Positive means
    # sample is outside the approximate solid and clearance is available.
    q=np.stack([np.abs(local[:,0]+.0006)-.0064,np.abs(local[:,2]-z0)-.00105,np.abs(ty-.0875)-.0425],axis=1)
    return np.linalg.norm(np.maximum(q,0),axis=1)+np.minimum(q.max(1),0)
digit_masks=[np.array([name.startswith(f'finger{i}-') and name.endswith('.R') for name in dn]) for i in range(1,6)]
init=fit.x.copy();scales=np.array([.010,.010,.010]+[30.,30.]*4)
def mesh_objective(unit):
    x=init+unit*scales;points,_=evaluate_skin(x);cent=x[:3]
    sd=strap_sdf(sample_mesh(points),cent)
    positive=strap_sdf(points,cent)
    # No optimizer reward for vertices inside the strip; robust near-surface
    # percentile ensures contact extends beyond a single accidental point.
    loss=float(np.sum(np.minimum(sd-.0002,0)**2))*3.0e6
    for mask in digit_masks:
        ds=positive[mask]
        near=np.quantile(np.abs(ds),.035)
        loss+=((max(0.,near-.0018)/.0025)**2)
    # Mild prior on anatomical clearance and previous fit; geometry check
    # dominates over animation stylization.
    loss+=float(np.sum(residual(x)**2))*.16
    loss+=float(np.sum(unit**2))*.015
    return loss
bounds=[((a-b)/c,(z-b)/c) for a,b,c,z in zip(lo,init,scales,hi)]
# First adjust only the arm-relative grip center, then optimize eight flexion
# DOFs. Runs offline outside the engine on the actual source mesh.
ref=minimize(mesh_objective,np.zeros_like(init),method='Powell',bounds=bounds,options={'maxiter':12,'maxfev':1400,'xtol':.006,'ftol':.002})
review3_x=init+ref.x*scales
# Review3 removed modeled strap intrusion but only index+middle had close
# samples. Refine the thumb's opposition and all four digits to the *actual
# sampled source handle surface*, maintaining positive SDF clearance.
init4=np.r_[review3_x,np.zeros(4)]; scales4=np.r_[scales,[20.,20.,20.,20.]]
lo4=np.r_[lo,[-26.,-22.,-28.,-25.]];hi4=np.r_[hi,[26.,22.,28.,25.]]
def objective4(u):
    x=init4+u*scales4;points,_=evaluate_skin(x);cent=x[:3]
    sd=strap_sdf(sample_mesh(points),cent)
    loss=float(np.sum(np.minimum(sd-.00005,0)**2))*4.0e6
    actual,_=surface_tree.query(points-cent)
    for digit,mask in enumerate(digit_masks,1):
        near=np.quantile(actual[mask],.020 if digit==1 else .028)
        loss+=((max(0.,near-.0014)/.002)**2)*(2.2 if digit==1 else 1.)
    loss+=float(np.sum(residual(x[:11])**2))*.08
    loss+=float(np.sum(u**2))*.014
    return loss
bounds4=[((a-b)/c,(z-b)/c) for a,b,c,z in zip(lo4,init4,scales4,hi4)]
ref4=minimize(objective4,np.zeros_like(init4),method='Powell',bounds=bounds4,options={'maxiter':12,'maxfev':1750,'xtol':.009,'ftol':.002})
review4_x=init4+ref4.x*scales4
center=review4_x[:3]
skin_pts,rotations=evaluate_skin(review4_x)
handle_pts=(handle-anchor)@tool_basis.T+center
tree=cKDTree(handle_pts);dist,_=tree.query(skin_pts)
mesh_contact=[]
for digit,mask in enumerate(digit_masks,1):
    dd=dist[mask];mesh_contact.append({'digit':digit,'surface_sample_count':int(mask.sum()),'actual_nearest_handle_vertex_m':float(dd.min()),'sample_count_within_3mm':int((dd<.003).sum())})
candidate_pen=penetration(skin_pts,tool_basis,center,anchor)
report=[]
for digit in range(2,6):
    angles=flex(review4_x,digit);pts,_=chain(digit,angles)
    report.append({'digit':digit,'angles_deg':angles.tolist(),'centerline_clearance_to_strip_m':strap_clearance(pts,center).tolist(),'tip_wrist_m':pts[-1].tolist()})
quats={nodes[i]['name']:Rot.from_matrix(m[:3,:3]).as_quat().tolist() for i,m in rotations.items()}
info={'source_avatar':str(HUMAN.relative_to(ROOT)),'avatar_sha256':hashlib.sha256(HUMAN.read_bytes()).hexdigest(),'source_tool':str(CAN.relative_to(ROOT)),'tool_sha256':hashlib.sha256(CAN.read_bytes()).hexdigest(),'strap_anchor_tool_m':anchor.tolist(),'strap_samples':int(len(handle_pts)),'actual_strap_center_wrist_m':center.tolist(),'tool_basis_columns_in_wrist':tool_basis.T.tolist(),'finger_rotations_quaternion_xyzw':quats,'solver':{'success':bool(fit.success),'loss':float(fit.cost),'iterations':int(fit.nfev),'mesh_refinement_evaluations':int(ref.nfev),'mesh_refined_loss':float(ref.fun),'actual_surface_refinement_evaluations':int(ref4.nfev),'actual_surface_refinement_loss':float(ref4.fun),'thumb_adjust_deg':review4_x[11:].tolist()},'digits':report,'mesh_contact_vertex_metrics':mesh_contact,'baseline_source_idle_mesh_contact_vertex_metrics':baseline_contact,'baseline_approx_strap_intrusion':baseline_pen,'candidate_approx_strap_intrusion':candidate_pen,'limitations':'Original A28 rig/skin source; actual measured handle point cloud. Vertex distances and approximate strap interior sample counts are not continuous skin/tool collision proof. Native side/front/first-person review required.'}
(OUT/'grip-fit-review4.json').write_text(json.dumps(info,indent=2))
print(json.dumps({'success':fit.success,'center':center.tolist(),'loss':fit.cost,'contact':mesh_contact,'baseline_contact':baseline_contact,'penetration_before':baseline_pen,'penetration_after':candidate_pen},indent=2))
