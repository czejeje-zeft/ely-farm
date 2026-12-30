"""Receipts for actual source-owner mask and before-after, not semantic visual acceptance."""
import argparse,pathlib,hashlib,json,numpy as np
from PIL import Image
P=pathlib.Path;sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
p=argparse.ArgumentParser();p.add_argument('--out',type=P,required=True);p.add_argument('--accepted-terrain',type=P,required=True);a=p.parse_args()
d=a.out;proof=json.loads((d/'a149-tree-proof.json').read_text());accept=json.loads(a.accepted_terrain.read_text());restore=json.loads((d/'a149-restoration.json').read_text())
assert proof['actual_world'] and proof['qa_only'] and proof['candidate_visual_acceptance_pending'] and proof['original_source_restored'] and proof['one_focus_near_only'] and proof['scenario']==accept['scenario']
assert proof['accepted_terrain_receipt_sha256']==sha(a.accepted_terrain) and all(restore['flags'].values())
assert proof['source_texture_receipt']['total_triangles']==108520 and proof['candidate_texture_receipt']['total_triangles']==93138 and proof['runtime_mid_far_shadow_unchanged']
rows=[]
for v in proof['views']:
 dist=int(v['distance_m']);assert abs(v['actual_distance_m']-dist)<.003 and v['forced_near_camera_diagnostic']
 ar,mr,br=v['rows'];arr=[]
 for r in [ar,mr,br]:
  assert r['size']==[1280,700] and r['frames_observed']>=4 and r['msaa_3d']==0 and r['camera']==ar['camera'] and r['clock']==ar['clock']
  fp=d/(r['tag']+'.png');im=np.array(Image.open(fp).convert('RGB'),dtype=np.int16);assert im.shape==(700,1280,3);arr.append(im)
 x,m,y=arr;mask=(m[:,:,0]>135)&(m[:,:,2]>135)&(m[:,:,1]<np.minimum(m[:,:,0],m[:,:,2])-65)
 n=int(mask.sum());assert n>={2:10000,8:2500,20:400}[dist],(dist,n)
 delta=np.abs(x-y).mean(axis=2);ly=lambda im: .2126*im[:,:,0]+.7152*im[:,:,1]+.0722*im[:,:,2]
 ys,xs=np.where(mask)
 rows.append({'distance_m':dist,'source_mask_pixels':n,'source_mask_bbox':[int(xs.min()),int(ys.min()),int(xs.max()),int(ys.max())],'source_mask_mean_abs_delta':float(delta[mask].mean()),'outside_source_mask_mean_abs_delta':float(delta[~mask].mean()),'changed_gt8_ratio':float((delta>8).mean()),'source_mask_luma_median_before':float(np.median(ly(x)[mask])),'source_mask_luma_median_after':float(np.median(ly(y)[mask])),'raw_png_sha256':{r['tag']:sha(d/(r['tag']+'.png')) for r in [ar,mr,br]}})
assert [r['distance_m'] for r in rows]==[2,8,20]
(d/'a149-native-visual-diagnostics.json').write_text(json.dumps({'scenario':proof['scenario'],'same_camera_actual':True,'source_owner_mask_only':True,'candidate_changed_silhouette_outside_source_mask_expected':True,'numeric_delta_not_visual_acceptance':True,'rows':rows},indent=2)+'\n')
print('A149_NATIVE_OWNER_MASK_SCORE_REVIEW_REQUIRED')
