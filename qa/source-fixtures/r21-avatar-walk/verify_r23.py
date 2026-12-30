#!/usr/bin/env python3
"""Verify native matched material diagnostic evidence, no visual acceptance decision."""
import json,pathlib,sys,math
from PIL import Image,ImageChops
p=pathlib.Path(sys.argv[1]);proof=json.loads((p/'proof.json').read_text());shot=json.loads((p/'shots.json').read_text());setup=json.loads((p/'material-setup.json').read_text());route=json.loads((p/'route.json').read_text());repro=json.loads((p/'R21-reproduction.json').read_text());
assert repro['status']=='exact_bytes' and not repro['source_cache_used'] and repro['glb_sha256']==setup['source_asset_SHA']=='81c73ad1c31d6e7919d1f70dcd9dd99504bd9fbf6858e7b375d39d0f8d137c9b' and repro['walk_sha256']==setup['source_walk_SHA']=='2547da0fcc5cc7191503cc2ebb7c01b248ae8a160768c0ca2d0160dc3cbb3a7d'
assert proof['actual_world'] and proof['native_raster'] and proof['renderer']!='headless' and proof['original_A94_motor_and_collision_preserved'] and proof['original_A94_kept_for_idle_jog_actions'] and not proof['visual_acceptance'] and not proof['physical_slope_acceptance']
assert proof['root_removed_error_m']<=.001 and len(route)==3 and all(q['endpoint_error_m']<.48 and q['actual_forward_input_frames']>0 for q in route)
assert setup==proof['material_setup'] and setup['eye_triangles']==252 and setup['non_eye_mask_overlap']==0 and setup['original_hair_transparency']==4 and setup['candidate_hair_transparency']==3
assert all(setup[k] for k in ('same_source_head_albedo','same_source_head_normal','same_hair_alpha_texture','hair_roughness_unchanged','hair_specular_unchanged','exact_original_specular_RGB_source'))
assert setup['source_sampler_filter']==3 and setup['source_sampler_repeat'] and setup['source_uv_transform_identity']
assert len(setup['texture_raw_sha256'])==6 and [x['verts'] for x in setup['original_surface_records']]==[2597,1662,544]
assert proof['exact_R21_appearance_restored']=={'unchanged_original_surfaces':True,'head_override':False,'hair_override':False,'body_override':False}
assert proof['exact_same_pose_camera_triplets']==len(shot)==4 and len({q['label'] for q in shot})==2 and {q['distance'] for q in shot}=={'close','medium'}
for r in shot:
 assert r['same_state'] and r['matched_state']['floor'] and r['matched_state']['source_clip']=='Walk' and len(r['matched_state']['candidate_pose_digest'])==64
 assert r['original_restored']==proof['exact_R21_appearance_restored']
 assert [a['mode'] for a in r['files']]==['R21','R23-head','R23-full'] and [a['material']['head_override'] for a in r['files']]==[False,True,True] and [a['material']['hair_override'] for a in r['files']]==[False,False,True] and all(a['exact_state'] and not a['material']['body_override'] and a['material']['unchanged_original_surfaces'] for a in r['files'])
 images=[]
 for a in r['files']:
  im=Image.open(p/a['file']).convert('RGB');assert list(im.size)==a['size']==[1280,720];images.append(im)
 assert ImageChops.difference(images[0],images[1]).getbbox() is not None and ImageChops.difference(images[1],images[2]).getbbox() is not None, 'candidate materials did not change rendered pixels '+r['label']+'/'+r['distance']
print('R23_ACTUAL_WORLD_MATERIAL_DIAGNOSTIC_COMPLETE_REVIEW_REQUIRED',len(shot),'matched material triplets; original R21 body/identity/pose/material restored; actual visual acceptance pending')
