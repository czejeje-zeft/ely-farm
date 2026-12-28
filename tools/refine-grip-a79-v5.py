"""A79 revision 5: reject extended pinky; fit stronger digit flex and splay against actual strap."""
from pathlib import Path
src=Path(__file__).with_name('build-grip-a79.py')
exec(compile(src.read_text().split('init=fit.x.copy()')[0],str(src),'exec'))
prior=json.loads((OUT/'grip-fit-review4.json').read_text())
base=np.r_[prior['actual_strap_center_wrist_m'],np.array([a['angles_deg'][:2] for a in prior['digits']]).ravel(),prior['solver']['thumb_adjust_deg']]
# Retain all prior fingers except ring and little finger; allow little finger
# physiological flex and interdigital abduction plus distal flex ratio.
oldchain=chain
shift=0.;extra_dip=0.
def chain(digit,angles):
    if digit!=5: return oldchain(digit,angles)
    P=base_local[digit].copy(); poses=[];ql={}
    angles=angles.copy();angles[-1]+=extra_dip
    for k,(i,ang) in enumerate(zip(finger_indices[digit],angles)):
        local=rest[i].copy();axis=P[:3,:3].T@axes[digit]
        local[:3,:3]=Rot.from_rotvec(axis*np.deg2rad(ang)).as_matrix()@local[:3,:3]
        if k==0:
            az=P[:3,:3].T@np.array([0.,0.,1.]);local[:3,:3]=Rot.from_rotvec(az*np.deg2rad(shift)).as_matrix()@local[:3,:3]
        ql[i]=local;P=P@local;poses.append(P)
    return np.array([p[:3,3] for p in poses]+[poses[-1][:3,3]+poses[-1][:3,1]*segments[digit]]),ql
idx=[0,1,2,7,8,9,10]
start=np.r_[base[idx],0.,0.];start[5:7]=[62,60]
scale=np.array([.002,.002,.002,20.,20.,20.,20.,20.,14.])
low=np.r_[base[:3]-.004,55.,32.,45.,45.,-24.,-10.];high=np.r_[base[:3]+.004,90.,87.,95.,100.,24.,18.]
def unpack(u):
    global shift,extra_dip
    z=start+u*scale;x=base.copy();x[idx]=z[:7];shift=z[7];extra_dip=z[8];return x

def objective(u):
    x=unpack(u);points,_=evaluate_skin(x);cent=x[:3];sd=strap_sdf(sample_mesh(points),cent)
    loss=float(np.sum(np.minimum(sd-.00015,0)**2))*7.0e6
    actual,_=surface_tree.query(points-cent)
    for digit,mask in enumerate(digit_masks,1):
        near=np.quantile(actual[mask],.018 if digit==5 else .023)
        loss+=((max(0.,near-.0016)/.002)**2)*(3.0 if digit==5 else 2.0)
    # Require the pinky distal pad wraps around the strip instead of extending below it;
    # no false palm clipping: actual skin sdf remains the primary penalty.
    p,_=chain(5,flex(x,5));end=np.array([p[-1,1]-curved_center(p[-1,0],cent),p[-1,2]-cent[2]])
    loss+=np.sum((end-np.array([-.009,.002]))**2)*1400.
    loss+=np.sum(u*u)*.018
    return loss
bounds=[((a-b)/c,(z-b)/c) for a,b,c,z in zip(low,start,scale,high)]
ref=minimize(objective,np.zeros_like(start),method='Powell',bounds=bounds,options={'maxiter':18,'maxfev':2600,'xtol':.005,'ftol':.001})
x=unpack(ref.x);center=x[:3];points,rots=evaluate_skin(x);dist,_=cKDTree((handle-anchor)@tool_basis.T+center).query(points)
contacts=[];report=[]
for digit,mask in enumerate(digit_masks,1):
    dd=dist[mask];contacts.append({'digit':digit,'surface_sample_count':int(mask.sum()),'actual_nearest_handle_vertex_m':float(dd.min()),'sample_count_within_3mm':int((dd<.003).sum())})
    if digit>1:
        a=flex(x,digit);p,_=chain(digit,a);report.append({'digit':digit,'angles_deg':a.tolist(),'centerline_clearance_to_strip_m':strap_clearance(p,center).tolist(),'tip_wrist_m':p[-1].tolist()})
info=prior.copy();info.update(actual_strap_center_wrist_m=center.tolist(),finger_rotations_quaternion_xyzw={nodes[i]['name']:Rot.from_matrix(m[:3,:3]).as_quat().tolist() for i,m in rots.items()},digits=report,mesh_contact_vertex_metrics=contacts,candidate_approx_strap_intrusion=penetration(points,tool_basis,center,anchor));info['solver_revision5']={'loss':float(ref.fun),'evals':int(ref.nfev),'pinky_splay_deg':float(shift),'pinky_extra_dip_deg':float(extra_dip)}
(OUT/'grip-fit-review5.json').write_text(json.dumps(info,indent=2));print(json.dumps({'fit':info['solver_revision5'],'intrusion':info['candidate_approx_strap_intrusion'],'contact':contacts,'digits':report},indent=2))
