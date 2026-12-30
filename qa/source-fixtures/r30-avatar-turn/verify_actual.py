#!/usr/bin/env python3
"""Strict actual proof completeness, then separate physical acceptance gates (failed physical gates archived, no release)."""
import json,math,sys,pathlib
from PIL import Image
out=pathlib.Path(sys.argv[1]);proof=json.loads((out/'turn-proof.json').read_text());rows=json.loads((out/'turn-ticks.json').read_text());shots=json.loads((out/'turn-shots.json').read_text())
assert proof['protected_base']=='56b244f1e1b595c797024634b1ff48f5e041d8f6'
assert proof['native_raster'] and proof['actual_world'] and proof['same_camera'] and proof['original_appearance_and_clip_restored']
assert proof['R26_near_exact_review_mesh'] and proof['mapped_sole_count']==162 and proof['native_rest_match_mm']<.1
assert proof['source_turn_sha256']=='2844a79eb1ec98bbbdc0b3ae6d0c011d4ba43c6fc422a700e92eb262831297cd'
assert not proof['visual_acceptance'] and not proof['physical_slope_acceptance'] and not proof['walk_transition_acceptance'] and not proof['production_install']
assert set(rows)=={'snap','authored'} and all(len(r)==141 and [x['tick'] for x in r]==list(range(141)) for r in rows.values())
assert len(shots)==10 and {(s['mode'],s['tick']) for s in shots}=={(m,t) for m in rows for t in [0,35,70,105,140]}
for s in shots:
 p=out/s['file'];assert p.stat().st_size>20000
 with Image.open(p) as im:assert im.size==(1280,720);im.verify()
assert all(x['camera']==shots[0]['camera'] for x in shots)
# New visual visibility/clock diagnostic preconditions. The original 18 physical gates remain byte-for-byte.
assert proof.get('manual_clock_change') is False
preflight=json.loads((out/'camera-preflight.json').read_text())
assert preflight==proof['camera_preflight'] and preflight['ok'] and preflight['actual_five_source_poses']
sel=preflight['selected'];assert sel['ray_frustum_clear'] and len(sel['five_pose_ray_frustum'])==5
assert all(x['ok'] and x['rays']['ok'] and x['rays']['ray_count']==22 and x['projection']['ok'] and x['actual_skinned_vertices']>=5000 for x in sel['five_pose_ray_frustum'])
def mask_ok(m):
 return m['ok'] and m['same_camera_native_visible_hidden_restored'] and m['clock_unchanged_while_paused'] and m['changed_stable_sample_count']>=1200 and min(m['changed_upper_mid_lower_samples'])>=200 and m['changed_stable_sample_count']/m['tested_samples']>=.05
assert mask_ok(sel['owner_mask'])
assert all(s['ray_frustum']['ok'] and s['ray_frustum']['rays']['ok'] and s['ray_frustum']['rays']['ray_count']==22 and s['ray_frustum']['projection']['ok'] and s['ray_frustum']['actual_skinned_vertices']>=5000 and mask_ok(s['owner_mask']) for s in shots)
clock=[x['clock_ms'] for mode in ('snap','authored') for x in rows[mode]]
assert len(clock)==282 and all(y>=x for x,y in zip(clock,clock[1:])) and clock[-1]>clock[0]
assert all(y['clock_ms']>=x['clock_ms'] for x,y in zip(shots,shots[1:]))
def mag(v):return math.sqrt(sum(float(t)**2 for t in v))
def p95(a):return sorted(a)[math.ceil(.95*len(a))-1]
def diff(a):return [y-x for x,y in zip(a,a[1:])]
def kinematics(a):
 d=diff(a);dd=diff(d);ddd=diff(dd)
 return {'max_step_deg':max(map(abs,d))*180/math.pi,'max_speed_deg_s':max(map(abs,d))*60*180/math.pi,'max_accel_deg_s2':max(map(abs,dd))*3600*180/math.pi,'max_jerk_deg_s3':max(map(abs,ddd))*216000*180/math.pi}
def same_collider(a,b):
 return all(x==y for x,y in zip([x[k] for x in a for k in ('path','shape','disabled','local_transform')],[x[k] for x in b for k in ('path','shape','disabled','local_transform')])) and len(a)==len(b)
pre=proof['prior_colliders'];post=proof['restored_colliders'];assert same_collider(pre,post)
summary={}
for mode,seq in rows.items():
 stance=[];anchor=[];hits=[];owners=set();norm=[];pen=[];basis=[];drift=[];collider_drift=[]
 for row in seq:
  c=row['contact'];assert len(c['hits'])==2 and sum(c['hits'])<=162
  assert all(math.isfinite(v) for v in [row['position_drift_m'],row['rendered_heading_rad'],row['source_or_snap_heading_rad'],row['heading_error_rad']])
  hits.append(sum(c['hits']));owners.update(c['hit_owners']);norm.append(c['normal_y_min']);pen.append(c['penetration_m']);basis.append(row['double_yaw_basis_error_rad']);drift.append(row['position_drift_m'])
  assert same_collider(pre,row['colliders'])
  for a,b in zip(pre,row['colliders']):collider_drift.append(mag([x-y for x,y in zip(a['world_origin'],b['world_origin'])]))
  for side in range(2):
   if c['stance'][side] and c['hits'][side]>0:stance.append(abs(c['min_m'][side]))
   if c['horizontal_anchor_drift_m'][side] is not None:anchor.append(c['horizontal_anchor_drift_m'][side])
 assert stance and anchor
 yaw=[x['rendered_heading_rad'] for x in seq];source=[x['source_or_snap_heading_rad'] for x in seq]
 summary[mode]={'ticks':len(seq),'contact_hits_min':min(hits),'support_count':len(stance),'normal_y_min':min(norm),'owners':sorted(owners),'max_penetration_mm':max(pen)*1000,'support_p95_abs_mm':p95(stance)*1000,'support_worst_abs_mm':max(stance)*1000,'anchor_worst_mm':max(anchor)*1000,'motor_position_max_mm':max(drift)*1000,'model_position_max_mm':max(x['body_origin_drift_m'] for x in seq)*1000,'collider_origin_max_mm':max(collider_drift,default=0)*1000,'floor_ticks':sum(bool(x['floor']) for x in seq),'max_abs_real_velocity_m_s':max(mag(x['real_velocity']) for x in seq),'max_heading_error_deg':max(abs(x['heading_error_rad']) for x in seq)*180/math.pi,'max_isolated_source_heading_error_deg':max(abs(x['source_or_snap_heading_rad']-x['expected_isolated_native_heading_rad']) for x in seq)*180/math.pi,'max_motor_heading_error_deg':max(abs(x['motor_yaw_delta']-x['source_or_snap_heading_rad']) for x in seq)*180/math.pi,'max_double_yaw_basis_error_deg':max(basis)*180/math.pi,'source_endpoint_deg':source[-1]*180/math.pi,'rendered_endpoint_deg':yaw[-1]*180/math.pi,'motor_endpoint_deg':seq[-1]['motor_yaw_delta']*180/math.pi,'rendered_yaw':kinematics(yaw),'source_yaw':kinematics(source)}
a=summary['authored'];s=summary['snap']
gates={'all_162_real_surface_rays_each_tick':a['contact_hits_min']==162,'real_flat_support':a['normal_y_min']>=.98,'floor_all_ticks':a['floor_ticks']==141,'penetration_at_most_2mm':a['max_penetration_mm']<=2,'support_p95_at_most_3mm':a['support_p95_abs_mm']<=3,'support_worst_at_most_5mm':a['support_worst_abs_mm']<=5,'anchor_at_most_10mm':a['anchor_worst_mm']<=10,'stationary_motor_at_most_2mm':a['motor_position_max_mm']<=2,'model_origin_at_most_2mm':a['model_position_max_mm']<=2,'collider_origin_at_most_2mm':a['collider_origin_max_mm']<=2,'single_yaw_basis_at_most_0_25deg':a['max_double_yaw_basis_error_deg']<=.25,'source_heading_match_at_most_0_25deg':a['max_heading_error_deg']<=.25,'exact_isolated_source_heading_match_at_most_0_25deg':a['max_isolated_source_heading_error_deg']<=.25,'motor_heading_match_at_most_0_25deg':a['max_motor_heading_error_deg']<=.25,'endpoint_90deg':all(abs(a[k]-90)<=.25 for k in ['source_endpoint_deg','rendered_endpoint_deg','motor_endpoint_deg']),'authored_max_step_below_10deg':a['rendered_yaw']['max_step_deg']<10,'yaw_jerk_reduced_vs_snap':a['rendered_yaw']['max_jerk_deg_s3']<s['rendered_yaw']['max_jerk_deg_s3'],'same_original_colliders_and_restore':True}
result={'diagnostic_complete':True,'actual_deck_turn_physical_gates':gates,'actual_deck_turn_physical_pass':all(gates.values()),'comparison':summary,'unchanged_native_camera':True,'actual_subject_visible_at_all_10_frames':True,'min_mask_stable_samples':min(s['owner_mask']['changed_stable_sample_count'] for s in shots),'min_mask_band_samples':min(min(s['owner_mask']['changed_upper_mid_lower_samples']) for s in shots),'monotonic_actual_clock':True,'live_clock_elapsed_ms':clock[-1]-clock[0],'visual_acceptance':False,'walk_transition_acceptance':False,'physical_slope_acceptance':False,'production_install':False}
(out/'turn-acceptance.json').write_text(json.dumps(result,indent=2)+'\n');print('R30_ACTUAL_NATIVE_TURN_DIAGNOSTIC_VERIFY',json.dumps(result))
