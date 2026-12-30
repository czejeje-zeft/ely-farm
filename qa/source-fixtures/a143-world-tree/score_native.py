"""Actual native one-target mango A/B diagnostic. No automated appearance acceptance."""
from pathlib import Path
from PIL import Image
import json,hashlib,argparse,numpy as np
p=argparse.ArgumentParser();p.add_argument('--out',type=Path,required=True);p.add_argument('--accepted-terrain',type=Path,required=True);a=p.parse_args();root=a.out
sha=lambda x:hashlib.sha256(x.read_bytes()).hexdigest()
r=json.loads((root/'a143-tree-pair-proof.json').read_text());parent=json.loads((root/'proof.json').read_text())
assert r['actual_world'] and r['qa_only'] and r['candidate_visual_acceptance_pending'] and r['one_focus_near_only'] and r['same_mid_far_shadow'] and r['original_world_restored']
assert r['accepted_terrain_receipt_sha256']==sha(a.accepted_terrain) and 1<=r['distance_m']<=3.5
assert parent['actual_world'] and parent['physical_preserved'] and parent['geometry_preserved'] and parent['a55_preserved'] and parent['camera_parity'] and parent['source_material_restored'] and parent['probe_update_restored']
both=r['rows'];assert [x['tag'] for x in both]==['a138-before','a143-after']
assert both[0]['camera']==both[1]['camera'] and both[0]['clock']==both[1]['clock'] and both[0]['size']==both[1]['size']==[1280,700]
assert all(x['frames_observed']>=4 and x['msaa_3d']==0 for x in both)
images=[root/(x['tag']+'.png') for x in both];rgb=[np.asarray(Image.open(x).convert('RGB'),dtype=float) for x in images]
assert rgb[0].shape==rgb[1].shape==(700,1280,3)
x,y=map(round,r['aim_px']);Y,X=np.indices(rgb[0].shape[:2]);roi=(abs(X-x)<=120)&(abs(Y-y)<=120);d=np.abs(rgb[0]-rgb[1])
def stat(mask):
 z=d[mask];return {'pixels':int(mask.sum()),'mae_rgb':float(z.mean()),'p95':float(np.percentile(z,95)),'changed':int((z.max(1)>0).sum())}
result={'diagnostic_only':True,'manual_visual_acceptance_required':True,'visual_accepted':False,'raw_sha256':{x.name:sha(x) for x in images},'target_240px_crop_proxy':stat(roi),'outside_target_proxy':stat(~roi),'full':stat(np.ones(rgb[0].shape[:2],bool)),'median_articulation_px_proxy':r['median_articulation_px_proxy'],'camera_distance_m':r['distance_m'],'candidate_near_triangles':48128,'baseline_near_triangles':50013,'native_frame_p95_ratio':both[1]['frame_ms_p95']/both[0]['frame_ms_p95'],'draw_calls_delta':both[1]['draw_calls']-both[0]['draw_calls'],'native_primitive_delta':both[1]['primitives']-both[0]['primitives'],'roi_not_semantic_leaf_mask':True,'not_hardware_or_android_fps':True,'scope':'One actual source A138 focus then A143 near only, same camera and light/terrain, no broad visual acceptance.'}
(root/'a143-independent-native-score.json').write_text(json.dumps(result,indent=2)+'\n');print('A143_NATIVE_INDEPENDENT_SCORE_REVIEW_REQUIRED')
