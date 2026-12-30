#!/usr/bin/env python3
"""Strict predeclared R22 actual-world contact and triplet gates. Write evidence even on rejection."""
import json,math,pathlib,statistics,sys
from PIL import Image,ImageChops
p=pathlib.Path(sys.argv[1]);proof=json.loads((p/'proof.json').read_text());ticks=json.loads((p/'all-stance-ticks.json').read_text());shots=json.loads((p/'shots.json').read_text());route=json.loads((p/'route.json').read_text());repro=json.loads((p/'R21-reproduction.json').read_text());errors=[]
def gate(ok,label):
 if not ok:errors.append(label)
def p95(values):return sorted(values)[math.ceil(.95*len(values))-1] if values else None
def maxv(values):return max(values) if values else None
gate(repro['status']=='exact_bytes' and not repro['source_cache_used'] and repro['glb_sha256']=='81c73ad1c31d6e7919d1f70dcd9dd99504bd9fbf6858e7b375d39d0f8d137c9b' and repro['walk_sha256']=='2547da0fcc5cc7191503cc2ebb7c01b248ae8a160768c0ca2d0160dc3cbb3a7d','exact R21 appearance and source animation identity')
gate(proof['actual_world'] and proof['native_raster'] and proof['renderer']!='headless' and proof['original_A94_motor_and_collision_preserved'] and proof['original_A94_kept_for_idle_jog_actions'] and not proof['visual_acceptance'] and not proof['physical_slope_acceptance'],'actual world, no release claim')
gate(proof['source_mask_rest_mapping_m']<=.0001,'exact source sole map')
gate(proof['root_removed_error_m']<=.001,'forward root not double counted')
gate(len(ticks)==proof['active_ticks']>=300 and len({int(x['tick']) for x in ticks})==len(ticks) and proof['walk_cycles']>=5,'every active actual tick, 5 cycles')
gate(len(route)==3 and [r['label'] for r in route]==['source-lawn','source-ramp','source-deck'] and all(r['endpoint_error_m']<.48 and r['actual_forward_input_frames']>0 for r in route),'same original physical route')
gate(proof['exact_same_pose_camera_triplets']==len(shots)>=5 and sum(r['label'].startswith('source-lawn') for r in shots)>=2 and sum(r['label'].startswith('source-ramp') for r in shots)>=2 and sum(r['label'].startswith('source-deck') for r in shots)>=1,'lawn/ramp/deck native raster evidence')
for r in shots:
 gate(r['same_state'] and r['matched_state']['floor'] and r['matched_state']['source_clip']=='Walk','same state '+r['label'])
 gate([x['mode'] for x in r['files']]==['A94','R21','R22'] and all(x['exact_state'] for x in r['files']),'matched triplet '+r['label'])
 gate(all(r['contact_actual_a94'][side].get('n',0)>0 for side in ('L','R')),'A94 exact native sole witness '+r['label'])
 images=[]
 for a in r['files']:
  im=Image.open(p/a['file']).convert('RGB');gate(list(im.size)==a['size']==[1280,720],'native resolution '+a['file']);images.append(im)
 gate(ImageChops.difference(images[0],images[1]).getbbox() is not None and ImageChops.difference(images[1],images[2]).getbbox() is not None,'nonidentical native images '+r['label'])
summary={};full_raw=[];full_corrected=[];raw_drift=[];corrected_drift=[];all_pen=[];all_hits=[];limits={'speed_mps':.18,'accel_mps2':2.,'jerk_mps3':30.};dynamic={k:[] for k in limits};nonroot=[];scale=[];length=[];angles=[];angular_speeds=[];angular_accels=[];angular_jerks=[];clamps=[];ankle_errors=[];singular=0
for tick in ticks:
 label=tick['route'];gate(label in ('source-lawn','source-ramp','source-deck'),'known route per tick')
 row=summary.setdefault(label,{'ticks':0,'active_side_samples':0,'raw_gaps':[],'corrected_gaps':[],'raw_drift':[],'corrected_drift':[],'max_penetration_m':0.,'colliders':{}});row['ticks']+=1
 nonroot.append(tick['nonroot_translation_m']);scale.append(tick['scale_error']);length.append(tick['max_segment_delta_m']);angles.append(tick['max_correction_angle_deg']);angular_speeds.append(tick['max_correction_angular_speed_deg_s']);angular_accels.append(tick['max_correction_angular_accel_deg_s2']);angular_jerks.append(tick['max_correction_angular_jerk_deg_s3']);
 for side in ('L','R'):
  a,b=tick['raw'][side],tick['corrected'][side];hit=int(b['hits']);all_hits.append(hit);w=tick['mask'][side]['weight']
  if b['min_m'] is not None:
   pen=max(0.,-b['min_m']);all_pen.append(pen);row['max_penetration_m']=max(row['max_penetration_m'],pen)
  cl=tick['ik'][side];singular+=bool(cl['singular']);clamps.append(cl['reach_clamp_m']);ankle_errors.append(cl['ankle_error_m'])
  for k,v in b['hit_counts'].items():row['colliders'][k]=row['colliders'].get(k,0)+v
  if w>=.85:
   row['active_side_samples']+=1;gate(a['hits']>=65 and hit>=65 and a['min_m'] is not None and b['min_m'] is not None,'stance ray miss tick '+str(tick['tick'])+' '+side)
   if a['min_m'] is not None and b['min_m'] is not None:
    full_raw.append(abs(a['min_m']));full_corrected.append(abs(b['min_m']));row['raw_gaps'].append(abs(a['min_m']));row['corrected_gaps'].append(abs(b['min_m']))
   rd=tick['raw_anchor_drift_m'][side];cd=tick['corrected_anchor_drift_m'][side];gate(rd is not None and cd is not None,'stance anchor missing '+str(tick['tick'])+' '+side)
   if rd is not None and cd is not None:raw_drift.append(rd);corrected_drift.append(cd);row['raw_drift'].append(rd);row['corrected_drift'].append(cd)
 for key in ('L','R','pelvis'):
  for met in limits:dynamic[met].append(tick['filter'][key][met])
gate(len(full_raw)==len(full_corrected)>100,'matched physical stance sample count')
gate(len(all_pen)>0 and max(all_pen)<=.00200001,'all actual weighted sole penetration <=2mm')
gate(p95(full_corrected) is not None and p95(full_corrected)<=.00500001,'actual fully active stance gap p95<=5mm')
gate(maxv(full_corrected) is not None and max(full_corrected)<=.01000001,'actual fully active stance worst gap<=10mm')
gate(corrected_drift and max(corrected_drift)<=.01000001,'actual anchored stance drift<=10mm')
gate(all(max(dynamic[k])<=v+max(.0001,.001*v) for k,v in limits.items()),'actual correction filter speed/accel/jerk caps')
gate(max(nonroot)<=1e-6 and max(scale)<=1e-6 and max(length)<=.0001,'original nonroot translation, scale and segment invariants')
gate(max(angles)<=18.0001 and max(angular_speeds)<=180.001,'actual correction rotation magnitude and speed')
gate(singular==0,'no singular ankle solve')
per_route={}
for label,r in summary.items():
 per_route[label]={k:v for k,v in r.items() if k not in ('raw_gaps','corrected_gaps','raw_drift','corrected_drift')};per_route[label].update({'raw_gap_p95_m':p95(r['raw_gaps']),'corrected_gap_p95_m':p95(r['corrected_gaps']),'raw_gap_worst_m':maxv(r['raw_gaps']),'corrected_gap_worst_m':maxv(r['corrected_gaps']),'raw_drift_worst_m':maxv(r['raw_drift']),'corrected_drift_worst_m':maxv(r['corrected_drift'])});gate(r['active_side_samples']>10,'every route has active stance coverage '+label)
res={'status':'TECHNICAL_PASS_REVIEW_REQUIRED' if not errors else 'TECHNICAL_REJECTED','actual_native_triplets':len(shots),'ticks':len(ticks),'fully_active_side_samples':len(full_corrected),'raw_gap_p95_m':p95(full_raw),'corrected_gap_p95_m':p95(full_corrected),'raw_gap_worst_m':maxv(full_raw),'corrected_gap_worst_m':maxv(full_corrected),'corrected_penetration_max_m':maxv(all_pen),'raw_drift_max_m':maxv(raw_drift),'corrected_drift_max_m':maxv(corrected_drift),'filter_max':{k:max(v) for k,v in dynamic.items()},'max_correction_angle_deg':max(angles),'max_correction_angular_speed_deg_s':max(angular_speeds),'max_correction_angular_accel_deg_s2':max(angular_accels),'max_correction_angular_jerk_deg_s3':max(angular_jerks),'max_nonroot_translation_m':max(nonroot),'max_scale_error':max(scale),'max_length_delta_m':max(length),'reach_clamp_m':maxv(clamps),'max_ankle_error_m':max([x for x in ankle_errors if x is not None],default=None),'singular':singular,'per_route':per_route,'gate_failures':errors,'visual_and_physical_android_release_accepted':False}
(p/'R22-technical-result.json').write_text(json.dumps(res,indent=2));print(json.dumps(res,indent=2));sys.exit(0 if not errors else 1)
