import pathlib as P,json,sys,hashlib
import numpy as np
from PIL import Image
out=P.Path(sys.argv[1]);q=json.loads((out/'proof.json').read_text())
assert q['base']=='2dec8ab1d2245c1d79e648ec31b449958afd55cb' and q['actual_native'] and q['stage_only'] and not q['continuous_play_claimed'] and q['visual_acceptance_pending']
views=q['views'];sites=[p+'-'+s for p in ['day','night'] for s in ['medium','close']]
assert [r['id'] for r in views]==[s+'-'+v for s in sites for v in ['baseline','candidate','restored']]
for period,p in q['reflection_captures'].items():
 assert p['face_size']==128 and p['distinct_face_count']>=4 and p['near_actual_world_hit_count']>=12 and p['panorama_size']==[512,256] and p['mip_count']>=8
 assert [r['name'] for r in p['faces']]==['px','nx','py','ny','pz','nz']
 assert sum(len(r['actual_near_world_rays']) for r in p['faces'])==p['near_actual_world_hit_count']
 for r in p['faces']:
  im=Image.open(out/(period+'-local-'+r['name']+'.png')).convert('RGB')
  assert im.size==(128,128) and hashlib.sha256(im.tobytes()).hexdigest()==r['rgb_sha'] and r['pixel_ray_uv_max_error']<=.002
 assert Image.open(out/(period+'-local-panorama.png')).size==(512,256)
assert sorted(q['reflection_captures'])==['day','night']
rows=[]
for i in range(0,12,3):
 a,b,c=views[i:i+3]
 assert a['contract']==b['contract']==c['contract']
 co=b['contract'];assert co['wall_total']==108 and co['gables']==4 and co['anchor_count']==51 and co['collision_count']==246 and co['fixtures']==45 and co['fault']==''
 p=b['finish'];p0=a['finish']
 for k in ['cabinets','fronts_adjusted','slab_count','backdrop']:
  assert p[k]==p0[k]==c['finish'][k],k
 s=p['s32'];assert s['source_sha']=='28f5015fe6272d131953adcb0ad4e7b4d5b07932f8b165b7a48f660da9eff453' and s['triangles']==22084 and s['new_visual_meshes']==16 and s['old_hidden_source_meshes']==16 and s['actual_new_collision_count']==0 and s['source_anchors_unchanged']
 bp=b['batch'];assert bp['visible_slab_entries']==6 and bp['visible_steel_entries']==0 and bp['visible_splash_entries']==2 and bp['mixed_non_target_exact'] and bp['unchanged_visible_groups']>0
 assert bp['new_triangles']==bp['old_triangles']+bp['added_triangles']-bp['removed_old_sink_triangles'] and bp['new_sink_visible_triangles']==22084 and bp['new_metal_groups']>0
 assert len(bp['old_affected'])+bp['unchanged_visible_groups']==bp['source_groups'] and all(v['exact_reconstructed'] for v in bp['old_affected']) and len(bp['removed_source_receipts'])==16
 r=b['metal_reflection'];period=a['id'].split('-')[0];assert r['faces']==q['reflection_captures'][period]['faces'] and len(r['metal_groups'])==bp['new_metal_groups'] and all(j['original_metallic']>.8 and j['original_roughness']>=.05 for j in r['metal_groups'])
 aa,bb,cc=[np.asarray(Image.open(out/(x['id']+'.png')).convert('RGB'),dtype=float) for x in (a,b,c)]
 assert aa.shape==bb.shape==cc.shape==(720,1280,3)
 mask=np.zeros((720,1280),dtype=bool)
 for x,y,X,Y in b['rois']:mask[y:Y,x:X]=True
 assert np.count_nonzero(mask)>1000
 d=np.abs(aa-bb).mean(2);restore=np.abs(aa-cc).mean(2)
 ma=float(d[mask].mean());mr=float(restore[mask].mean());assert ma>max(.75,mr*3) and mr<.35,(a['id'],ma,mr)
 rows.append({'site':a['id'],'roi_pixels':int(mask.sum()),'changed_roi_mae':ma,'restore_roi_mae':mr,'outside_roi_mae':float(d[~mask].mean()),'visual_acceptance_pending':True})
(out/'actual-pixel-receipt.json').write_text(json.dumps(rows,indent=2)+'\n')
print('S32_ACTUAL_NATIVE_SINK_PROOF_COMPLETE_VISUAL_REVIEW_PENDING',json.dumps(rows))
