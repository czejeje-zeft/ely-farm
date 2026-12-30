#!/usr/bin/env python3
"""Fail-closed actual native source review evidence; no visual or mobile acceptance."""
import json,pathlib,sys,struct,hashlib
p=pathlib.Path(sys.argv[1]);proof=json.loads((p/'proof.json').read_text());shots=proof['shots'];setup=proof['groom_setup']
assert proof['actual_world'] and proof['native_raster'] and proof['candidate_stage_only'] and not proof['visual_acceptance'] and not proof['physical_slope_acceptance']
assert proof['original_A94_motor_and_collision_preserved'] and proof['original_A94_kept_for_idle_jog_actions']
assert proof['exact_same_pose_camera_triplets']==len(shots)==4 and proof['active_ticks']>=30 and proof['travelled_m']>7 and proof['root_removed_error_m']<=.001
assert setup['same_identity_face_body'] and setup['same_original_skin'] and setup['no_material_override'] and setup['mid_budget_pass'] and setup['near_budget_pass']
assert setup['variants']['R26-near']['hair_triangles']==10452 and setup['variants']['R26-mid']['hair_triangles']==3516
assert setup['variants']['R21']['hair_triangles']==494
for k in ['R26-near','R26-mid']:
 r=setup['variants'][k];assert r['same_rig_rest'] and r['same_skin_binds'] and r['body_head_arrays_and_morphs_exact'] and r['original_material_pointer_all_surfaces']
weather=set();files=set()
for s in shots:
 assert s['same_state'] and s['original_restored']['original_R21_restored'] and s['original_restored']['skin_and_skeleton_and_materials_exact']
 assert s['weather']['actual_history_sample'];w=s['weather'];weather.add(w['label'])
 assert w['rain_mm_per_hr']<.25 and (w['cloud_cover_pct']<40 if w['label']=='day-clear' else w['cloud_cover_pct']>85)
 d=[];blend=set()
 for mode,row in zip(['R21','R26-near','R26-mid'],s['files']):
  assert row['mode']==mode and row['size']==[1280,720] and row['exact_state']
  groom=row['groom'];assert groom['mode']==mode and groom['mesh_same_as_selected'] and groom['skin_and_skeleton_and_materials_exact']
  blend.add(groom['blend_digest'])
  cost=row['diagnostic_render_cost'];assert cost['software_X11_not_mobile'] and all(len(cost[x])==8 for x in ['frame_ms','draw_calls','render_primitives'])
  f=p/row['file'];raw=f.read_bytes();assert raw[:8]==b'\x89PNG\r\n\x1a\n' and struct.unpack('>II',raw[16:24])==(1280,720)
  assert f.name not in files;files.add(f.name);d.append(hashlib.sha256(raw).hexdigest())
 assert len(set(d))==3 and len(blend)==1
assert weather=={'day-clear','overcast'} and len(files)==12
assert json.loads((p/'canonical-pre.json').read_text())==json.loads((p/'canonical-post.json').read_text())
assert proof['exact_R21_appearance_restored']['original_R21_restored']
print('R26R2_ACTUAL_NATIVE_GROOM_TRIPLETS_REVIEW_REQUIRED',len(shots),'historical clear and overcast',len(files),'original R21 restored; no physical Android/visual acceptance')
