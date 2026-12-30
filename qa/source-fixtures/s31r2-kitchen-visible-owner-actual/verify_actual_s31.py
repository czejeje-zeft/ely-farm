import pathlib as P,json,sys
import numpy as np
from PIL import Image
out=P.Path(sys.argv[1]);q=json.loads((out/'proof.json').read_text());assert q['actual_native'] and q['stage_only'] and not q['continuous_play_claimed'] and q['visual_acceptance_pending']
views=q['views'];assert [r['id'] for r in views]==[s+'-'+v for s in ['sink','stove'] for v in ['baseline','candidate','restored']]
rows=[]
for i in [0,3]:
 a,b,c=views[i:i+3]
 assert a['contract']==b['contract']==c['contract']
 p=b['finish'];assert p['slab_count']==6 and len(p['cabinets'])==3 and p['steel_count']>=3 and p['source_collision_untouched'] and len(p['backdrop']['actual_wall_rays'])==12 and p['backdrop']['l_shaped_continuous']
 assert all(v['setback_m']==.056 for v in p['cabinets'])
 bpr=b['visible_batch_proof'];assert bpr['visible_slab_entries']==6 and bpr['visible_steel_entries']==p['steel_count'] and bpr['visible_splash_entries']==2
 assert bpr['new_triangles']==bpr['old_triangles']+bpr['added_triangles'] and bpr['mixed_non_target_exact'] and bpr['unchanged_visible_groups']>0
 assert len(bpr['old_affected'])+bpr['unchanged_visible_groups']==bpr['source_groups']
 assert all(g['exact_reconstructed'] for g in bpr['old_affected']) and bpr['actual_visible_candidate']
 aa,bb,cc=[np.asarray(Image.open(out/(x['id']+'.png')).convert('RGB'),dtype=float) for x in (a,b,c)]
 assert aa.shape==bb.shape==cc.shape==(720,1280,3)
 mask=np.zeros((720,1280),dtype=bool)
 for x0,y0,x1,y1 in b['rois']:mask[max(0,y0):min(720,y1),max(0,x0):min(1280,x1)]=True
 assert np.count_nonzero(mask)>1000
 delta=np.abs(aa-bb).mean(axis=2);restore=np.abs(aa-cc).mean(axis=2)
 # A new visual change must occur inside actual projected cabinet region,
 # not only outside. Restoration small tolerance for temporal shader/noise.
 ma=float(delta[mask].mean());mr=float(restore[mask].mean())
 assert ma>max(.75,mr*3) and mr<.35,(a['id'],ma,mr)
 rows.append({'site':a['id'],'roi_pixels':int(mask.sum()),'changed_roi_mae':ma,'restore_roi_mae':mr,'outside_roi_mae':float(delta[~mask].mean()) if (~mask).any() else 0.,'source_pass':True,'visual_acceptance_pending':True})
(out/'actual-pixel-receipt.json').write_text(json.dumps(rows,indent=2)+'\n')
print('S31R2_ACTUAL_NATIVE_KITCHEN_PROOF_COMPLETE_VISUAL_REVIEW_PENDING',json.dumps(rows))
