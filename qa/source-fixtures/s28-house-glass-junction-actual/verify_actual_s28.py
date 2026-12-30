"""Stage-only actual native screenshot gate. Never asserts photoreal acceptance."""
import json,pathlib,hashlib,sys,math
import numpy as np
from PIL import Image
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def run(out):
 out=pathlib.Path(out);p=json.loads((out/'proof.json').read_text())
 assert p['base']=='2dec8ab1d2245c1d79e648ec31b449958afd55cb' and p['actual_native_world'] and p['stage_only'] and p['restored_exact_source'] and p['no_save_written'] and len(p['views'])==8
 records=[]
 crops=out/'s28-native-crops';crops.mkdir()
 for site in ['front','grazing']:
  rows=[next(v for v in p['views'] if v['id']==site+'-'+k) for k in ['baseline','glass','junction','restored']]
  assert all(v['scene_state']==rows[0]['scene_state'] and v['camera']==rows[0]['camera'] and v['roi']==rows[0]['roi'] and v['resolution']==rows[0]['resolution'] for v in rows)
  assert [v['glass_active'] for v in rows]==[False,True,False,False]
  assert [v['junction_active'] for v in rows]==[False,False,True,False]
  assert all(v['receipt']['all_source_guards'] and v['receipt']['wall_meshes']==108 and v['receipt']['gable_meshes']==4 and v['receipt']['fixture_count']==45 and v['receipt']['probe_count']==1 for v in rows)
  assert rows[0]['scene_state']['paused'] and rows[0]['scene_state']['fixture_count']==45
  assert abs(float(rows[0]['scene_state']['weather']['cloud_cover_pct'])-13.5)<.01 and abs(float(rows[0]['scene_state']['weather']['solar_wm2'])-794)<.01
  assert all(v['receipt']['plaster']==rows[0]['receipt']['plaster'] and v['receipt']['plaster']['albedo_color']=='e9e1d6ff' and v['receipt']['untouched_materials']==rows[0]['receipt']['untouched_materials'] and v['receipt']['original_a54_glass']==rows[0]['receipt']['original_a54_glass'] for v in rows)
  rec=[v['s28_receipt'] for v in rows]
  assert all(a['roles_verified'] and a['no_new_probe'] and a['no_screen_copy'] and a['single_visible_box_face'] and a['new_colliders']==0 and a['junction_triangles']==16 and a['source_tint']=='617a7524' and a['source_sky']==rec[0]['source_sky'] for a in rec)
  assert rec[0]==rec[-1] and not rec[-1]['glass_active'] and not rec[-1]['junction_active']
  roi=rows[0]['roi'];x,y,w,h=roi['pane']['rect']
  assert roi['pane']['ray_hits']>=18 and roi['angle_samples']>=65 and roi['sky_direction_samples']>=10
  med=roi['median_cos_incidence'];assert (med>=.8 if site=='front' else med<=.7)
  images=[Image.open(out/(v['id']+'.png')).convert('RGB') for v in rows]
  assert all(list(im.size)==rows[0]['resolution'] for im in images)
  width,height=images[0].size
  arr=[np.asarray(im,dtype=np.float32) for im in images]
  # 7x7 upper pane directional sample areas, actual physics ray hits
  mask=np.zeros((height,width),dtype=bool)
  for sx,sy in roi['sky_sample_pixels']:
   assert x<=sx<x+w and y<=sy<y+h
   mask[max(0,sy-3):min(height,sy+4),max(0,sx-3):min(width,sx+4)]=True
  # Ring around pane edges, not central wall, where actual junction may be visible.
  edge=np.zeros_like(mask);pad=14
  edge[max(0,y-pad):min(height,y+h+pad),max(0,x-pad):min(width,x+w+pad)]=True
  edge[y+pad:y+h-pad,x+pad:x+w-pad]=False
  def mae(a,b,m):return float(np.abs(arr[a]-arr[b])[m].mean())
  g=mae(0,1,mask);j=mae(0,2,edge);restore_sky=mae(0,3,mask);restore_edge=mae(0,3,edge)
  wall=roi['wall']['rect'];wx,wy,ww,wh=wall;wallmask=np.zeros_like(mask);wallmask[wy:wy+wh,wx:wx+ww]=True
  wall_delta=mae(0,1,wallmask)
  for v,im in zip(['baseline','glass','junction','restored'],images):
   im.crop((max(0,x-pad),max(0,y-pad),min(width,x+w+pad),min(height,y+h+pad))).save(crops/(site+'-'+v+'-window.png'))
  records.append({'site':site,'source_sha256':[sha(out/(v['id']+'.png')) for v in rows],'sample_angle_cos_median':med,'sky_hit_samples':roi['sky_direction_samples'],'glass_sky_sample_mae':g,'junction_edge_mae':j,'restore_sky_mae':restore_sky,'restore_edge_mae':restore_edge,'glass_wall_mae_control':wall_delta,'glass_signal':g>max(1.,3*restore_sky),'junction_signal':j>max(.5,3*restore_edge),'restore_stable':max(restore_sky,restore_edge)<=2.})
 # Do not assert image change is physical reflection rather than alpha change; inspect
 # actual recognizable photo sky direction, room transmission and no hallucinated scenery.
 result={'actual_native_state_guard_verified':True,'visually_reviewed':False,'visual_acceptance':False,'production_acceptance':False,'decision':'HOLD for visual inspection: actual angle dependent reflection vs opacity change; reveal depth and no halo/z-fight; source facade unchanged.','records':records}
 (out/'s28-visual-gate.json').write_text(json.dumps(result,indent=2)+'\n');print('S28_NATIVE_STATE_CAPTURE_VERIFIED_VISUAL_HOLD',json.dumps(result))
if __name__=='__main__':run(sys.argv[1])
