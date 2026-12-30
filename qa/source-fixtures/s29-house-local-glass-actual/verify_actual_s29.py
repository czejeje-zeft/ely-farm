"""Actual private-local reflection capture guard. Visual acceptance always separate."""
from pathlib import Path
import json,sys,hashlib,numpy as np
from PIL import Image
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
out=Path(sys.argv[1]);p=json.loads((out/'proof.json').read_text())
assert p['base']=='2dec8ab1d2245c1d79e648ec31b449958afd55cb' and p['actual_native_world'] and p['stage_only'] and p['restored_exact_source'] and p['no_save_written'] and len(p['views'])==8
crops=out/'s29-native-crops';crops.mkdir()
records=[]
for site in ['front','grazing']:
 variants=['baseline','sky-only','local-only','restored']
 v=[next(a for a in p['views'] if a['id']==site+'-'+k) for k in variants]
 assert [a['variant'] for a in v]==[0,1,2,0]
 assert all(a['scene_state']==v[0]['scene_state'] and a['camera']==v[0]['camera'] and a['roi']==v[0]['roi'] and a['resolution']==v[0]['resolution'] for a in v)
 assert all(a['receipt']['all_source_guards'] and a['receipt']['wall_meshes']==108 and a['receipt']['gable_meshes']==4 and a['receipt']['fixture_count']==45 and a['receipt']['probe_count']==1 and a['receipt']['plaster']==v[0]['receipt']['plaster'] and a['receipt']['plaster']['albedo_color']=='e9e1d6ff' and a['receipt']['untouched_materials']==v[0]['receipt']['untouched_materials'] and a['receipt']['original_a54_glass']==v[0]['receipt']['original_a54_glass'] for a in v)
 assert v[0]['scene_state']['paused'] and abs(float(v[0]['scene_state']['weather']['cloud_cover_pct'])-13.5)<.01 and abs(float(v[0]['scene_state']['weather']['solar_wm2'])-794)<.01
 for a in v:
  r=a['s29_receipt'];g=r['local_geometry']
  assert r['source_white_facade_still_verified'] and r['no_new_probe'] and r['only_exact_two_panes'] and r['single_face'] and g['private_world'] and g['tree_count']>=1 and g['reflected_triangles']<=90000 and g['original_main_sources_unchanged'] and not g['new_probe'] and not g['new_main_collision']
  rows=g['source_copy_rows'];assert sum(z['category'].startswith('pergola-') for z in rows)==16 and any(z['category'].startswith('courtyard-tree-') for z in rows)
  assert all(z['min_signed_m']>=-.00002 for z in rows)
 proof=v[2]['reflection_receipt'];assert proof==v[3]['reflection_receipt'] and proof['mirror']['ray_samples']==25 and proof['mirror']['max_direction_vector_error']<=.0001 and proof['upper_pane_geometry_hit_samples']>=3 and proof['geometry_coverage_samples']>=40 and proof['background_samples']>=40
 image=Image.open(out/(site+'-local-reflection-target.png')).convert('RGBA')
 target=np.array(image);assert image.size==(640,360) and np.any(target[:,:,3]>.5*255) and np.any(target[:,:,3]<.01*255)
 imgs=[Image.open(out/(a['id']+'.png')).convert('RGB') for a in v]
 assert all(list(i.size)==v[0]['resolution'] for i in imgs)
 maps=[np.array(i,dtype=np.float32) for i in imgs];roi=v[0]['roi'];x,y,w,h=roi['pane']['rect']
 mask=np.zeros(maps[0].shape[:2],bool);mask_hits=0
 for sx,sy in roi['sky_sample_pixels']:
  mx=min(639,max(0,639-int(sx*.5)));my=min(359,max(0,int(sy*.5)))
  if target[my,mx,3]>.5*255:
   mask[max(0,sy-2):sy+3,max(0,sx-2):sx+3]=True;mask_hits+=1
 assert mask_hits>=3 and np.any(mask)
 def mae(i,j,m):return float(np.abs(maps[i]-maps[j])[m].mean())
 delta=mae(1,2,mask);restore=mae(0,3,mask)
 wx,wy,ww,wh=roi['wall']['rect'];wall=np.zeros_like(mask);wall[wy:wy+wh,wx:wx+ww]=True
 for name,im in zip(variants,imgs):im.crop((max(0,x-12),max(0,y-12),min(im.width,x+w+12),min(im.height,y+h+12))).save(crops/(site+'-'+name+'.png'))
 records.append({'site':site,'native_png_sha':[sha(out/(a['id']+'.png')) for a in v],'local_target_sha':sha(out/(site+'-local-reflection-target.png')),'mirror_ray_error':proof['mirror']['max_direction_vector_error'],'actual_geometry_sample_hits':mask_hits,'local_vs_sky_rgb_mae':delta,'restore_rgb_mae':restore,'glass_wall_control_mae':mae(1,2,wall),'visible_signal':delta>max(1.,3*restore),'local_target_geometry_coverage':proof['geometry_coverage_samples'],'local_target_background_coverage':proof['background_samples']})
r={'actual_native_state_verified':True,'visual_acceptance':False,'production_acceptance':False,'decision':'HOLD for genuine source beam/tree reflection alignment and transparency review, no alpha/halo/double-tonemap artifact; no full exterior reflection claim.','records':records}
(out/'s29-visual-gate.json').write_text(json.dumps(r,indent=2)+'\n');print('S29_ACTUAL_STATE_AND_LOCAL_TARGET_VERIFIED_VISUAL_HOLD',json.dumps(r))
