#!/usr/bin/env python3
"""Fail-closed native diagnostic evidence checker. Does not approve visual or physical Android quality."""
import json,pathlib,sys,math
from PIL import Image
p=pathlib.Path(sys.argv[1]);proof=json.loads((p/'proof.json').read_text());shots=json.loads((p/'shots.json').read_text());route=json.loads((p/'route.json').read_text());recipe=json.loads((p/'R21-reproduction.json').read_text())
assert recipe['status']=='exact_bytes' and recipe['glb_sha256']=='81c73ad1c31d6e7919d1f70dcd9dd99504bd9fbf6858e7b375d39d0f8d137c9b' and recipe['walk_sha256']=='2547da0fcc5cc7191503cc2ebb7c01b248ae8a160768c0ca2d0160dc3cbb3a7d' and not recipe['source_cache_used']
assert proof['actual_world'] and proof['native_raster'] and proof['renderer']!='headless' and proof['candidate_stage_only'] and proof['original_A94_motor_and_collision_preserved'] and proof['original_A94_kept_for_idle_jog_actions'] and not proof['visual_acceptance'] and not proof['physical_slope_acceptance']
assert proof['technical_source_proof_sha256']=='a35caa23f2255792fb010c0eae6cadf894dc80d440967aaec679d77b061e608e'
assert proof['exact_same_pose_camera_pairs']==len(shots)>=3 and proof['active_ticks']>=30 and proof['root_removed_error_m']<=.001
assert len(route)==3 and [row['label'] for row in route]==['source-lawn','source-ramp','source-deck']
assert all(row['endpoint_error_m']<.48 and row['actual_forward_input_frames']>0 for row in route)
assert proof['travelled_m']>0 and proof['walk_cycles']>=1
for row in shots:
 assert row['same_state'] and row['matched_state']['floor'] and row['matched_state']['source_clip']=='Walk'; c=row['contact_actual_r21'];assert c['actual_native_ray_hits']>100 and math.isfinite(c['physical_min_m']) and c['model_root_removed_error_m']<=.001
 assert [x['mode'] for x in row['files']]==['A94','R21'] and all(x['exact_state'] for x in row['files'])
 for a in row['files']:
  f=p/a['file'];assert f.is_file();im=Image.open(f);im.load();assert list(im.size)==a['size']==[1280,720]
  assert im.convert('RGB').getextrema()!=((0,0),(0,0),(0,0))
 # Important: screenshots must actually differ; a pair of identical frames is not a visual substitution proof.
 from PIL import ImageChops
 a,b=[Image.open(p/x['file']).convert('RGB') for x in row['files']];assert ImageChops.difference(a,b).getbbox() is not None
print('R21_ACTUAL_WORLD_RASTER_DIAGNOSTIC_COMPLETE_REVIEW_REQUIRED',len(shots),'matched pairs; physical slope, visual and Android acceptance not claimed')
