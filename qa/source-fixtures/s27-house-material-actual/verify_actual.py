"""Independent actual native image/state gate. Pixel signal is NOT visual approval."""
import argparse,json,pathlib,hashlib,sys,math
from PIL import Image
import numpy as np
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def run(out):
 out=pathlib.Path(out);r=json.loads((out/'proof.json').read_text())
 assert r['actual_native_world'] and r['stage_only'] and r['restored_exact_source'] and r['no_save_written'] and r['visual_acceptance_pending']
 assert r['base']=='2dec8ab1d2245c1d79e648ec31b449958afd55cb' and len(r['views'])==8
 crops=out/'crops';assert not crops.exists();crops.mkdir()
 records=[];bad=[]
 for site in ('court','facade-near'):
  variants=['baseline','plaster','plaster-dielectric','restored']
  rows=[next(v for v in r['views'] if v['id']==site+'-'+k) for k in variants]
  assert all(v['scene_state']==rows[0]['scene_state'] and v['camera']==rows[0]['camera'] and v['resolution']==rows[0]['resolution'] and v['roi']==rows[0]['roi'] for v in rows)
  assert [v['plaster_active'] for v in rows]==[False,True,True,False]
  assert [v['glass_active'] for v in rows]==[False,False,True,False]
  recs=[v['receipt'] for v in rows]
  assert all(a['wall_meshes']==108 and a['gable_meshes']==4 and a['fixture_count']==45 and a['all_source_guards'] and a['existing_probe_only'] and a['no_geometry_change'] for a in recs)
  assert recs[0]['plaster']==recs[-1]['plaster']
  assert all(a['untouched_materials']==recs[0]['untouched_materials'] and a['probe_count']==recs[0]['probe_count'] for a in recs)
  assert rows[0]['scene_state']['paused'] and rows[0]['scene_state']['fixture_count']==45
  assert abs(float(rows[0]['scene_state']['weather']['cloud_cover_pct'])-13.5)<.01 and abs(float(rows[0]['scene_state']['weather']['solar_wm2'])-794)<.01
  imgs=[Image.open(out/(v['id']+'.png')).convert('RGB') for v in rows]
  assert all(list(im.size)==rows[0]['resolution'] for im in imgs)
  entry={'site':site,'native_full_frame_sha256':[sha(out/(v['id']+'.png')) for v in rows],'camera':rows[0]['camera'],'state_parity':True,'regions':{}}
  for role,ix in [('wall',1),('pane',2)]:
   roi=rows[0]['roi'][role];x,y,w,h=map(int,roi['rect']);assert roi['ray_hits']>=18 and roi['ray_tests']==25 and w>=15 and h>=15
   assert 0<=x and 0<=y and x+w<=imgs[0].width and y+h<=imgs[0].height
   box=(x,y,x+w,y+h);vals=[]
   for variant,im in zip(variants,imgs):
    roiim=im.crop(box);roiim.save(crops/(site+'-'+role+'-'+variant+'.png'));vals.append(np.array(roiim).astype(np.float64))
   restore=float(np.mean(np.abs(vals[0]-vals[3])))
   candidate=float(np.mean(np.abs(vals[ix-1]-vals[ix])))
   # Actual signal relative to native baseline/restoration jitter; conservative.
   signal=candidate>max(.5,3*restore)
   # Same white material identity already checked; independently flag gross
   # apparent material color change, not automatic photoreal acceptance.
   med0=np.median(vals[ix-1],axis=(0,1));med1=np.median(vals[ix],axis=(0,1))
   chroma=float(np.max(np.abs((med1-med1.mean())-(med0-med0.mean()))))
   stable=restore<=2.0
   gate=stable and signal and (role!='wall' or chroma<=8.)
   if not gate:bad.append(site+':'+role)
   entry['regions'][role]={'roi':roi,'candidate_mae':candidate,'restore_mae':restore,'median_chroma_delta':chroma,'restoration_image_stable':stable,'candidate_signal_above_restore_noise':signal,'review_signal_gate':gate}
   # Native pixel crops juxtaposed with no scaling; full PNGs remain primary.
   from PIL import ImageDraw
   sheet=Image.new('RGB',(w*4,h+22),(25,25,25));draw=ImageDraw.Draw(sheet)
   for j,(variant,im) in enumerate(zip(variants,imgs)):
    sheet.paste(im.crop(box),(j*w,22));draw.text((j*w+2,3),variant,fill='white')
   sheet.save(crops/(site+'-'+role+'-native-ab-strip.png'))
  records.append(entry)
 result={'actual_native_capture_verified':True,'source_scene_camera_exposure_terrain_clock_geometry_restored':True,'native_roi_gate_pending_visual_review':not bad,'hold_regions':bad,'rows':records,'visual_acceptance':False,'production_acceptance':False,'decision':'HOLD: independent human visual review required; measurable change does not establish realism.'}
 (out/'visual-gate.json').write_text(json.dumps(result,indent=2)+'\n')
 print('S27_ACTUAL_NATIVE_CAPTURE_VERIFIED_VISUAL_REVIEW_HOLD',json.dumps({'hold_regions':bad,'signal_eligible_for_review':not bad}))
if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('out',type=pathlib.Path);a=p.parse_args();run(a.out)
