"""Independent actual bark owner mask/appearance/performance diagnostic."""
import argparse,pathlib,json,hashlib,numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
P=pathlib.Path;p=argparse.ArgumentParser();p.add_argument('--out',type=P,required=True);p.add_argument('--accepted-terrain',type=P,required=True);a=p.parse_args();r=a.out
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
proof=json.loads((r/'a146-foreground-tree-proof.json').read_text());parent=json.loads((r/'proof.json').read_text())
assert proof['actual_world'] and proof['qa_only'] and proof['candidate_visual_acceptance_pending'] and proof['one_focus_near_only'] and proof['original_source_restored']
assert proof['accepted_terrain_receipt_sha256']==sha(a.accepted_terrain)
for k in ['actual_world','physical_preserved','geometry_preserved','a55_preserved','camera_parity','source_material_restored','probe_update_restored']:assert parent[k]
assert [x['distance_m'] for x in proof['views']]==[2.0,8.0]
scores=[]
for view in proof['views']:
 dist=int(view['distance_m']);assert abs(view['actual_distance_m']-dist)<=.002 and view['actual_near_lod']==0
 rows=view['rows'];tags=[f'a146-{dist}m-{x}' for x in ['before','bark-owner-mask','after']];assert [x['tag'] for x in rows]==tags
 assert all(x['camera']==rows[0]['camera'] and x['clock']==rows[0]['clock'] and x['size']==[1280,700] and x['msaa_3d']==0 and x['frames_observed']>=4 for x in rows)
 paths=[r/(tag+'.png') for tag in tags];before,marker,after=[np.asarray(Image.open(x).convert('RGB'),dtype=float) for x in paths]
 assert before.shape==marker.shape==after.shape==(700,1280,3)
 # Actual visible source bark primitive only, subtract any coincidental magenta
 # from untouched source frame. No semantic guess/hand-drawn ROI.
 mag=lambda im:(im[:,:,0]>=170)&(im[:,:,2]>=170)&(im[:,:,1]<=65)&((im[:,:,0]-im[:,:,1])>=100)&((im[:,:,2]-im[:,:,1])>=100)
 mask=mag(marker)&~mag(before)
 count=int(mask.sum());assert count>=(10000 if dist==2 else 100),('actual bark pixel owner mask too small',dist,count)
 d=np.abs(before-after);Y=np.array([.2126,.7152,.0722])
 def grad(im):
  y=gaussian_filter(im@Y,.75);dy,dx=np.gradient(y);return np.sqrt(dx*dx+dy*dy)
 g,h=grad(before),grad(after)
 # Mask edge pixels have a legitimate geometry shift; outside ROI drift is
 # reported separately, not mislabeled as bark improvement or visual acceptance.
 ext=~mask
 s={'distance_m':dist,'actual_bark_owner_mask_pixels':count,'mask_coverage':count/mask.size,'raw_sha256':{x.name:sha(x) for x in paths},'bark_rgb_abs_delta_mean':float(d[mask].mean()),'bark_rgb_change_gt8_fraction':float((d[mask].max(1)>8).mean()),'bark_gradient_median_before':float(np.median(g[mask])),'bark_gradient_median_after':float(np.median(h[mask])),'bark_gradient_p90_before':float(np.percentile(g[mask],90)),'bark_gradient_p90_after':float(np.percentile(h[mask],90)),'outside_bark_rgb_abs_delta_mean':float(d[ext].mean()),'outside_bark_rgb_change_gt8_fraction':float((d[ext].max(1)>8).mean()),'source_p95_ms':rows[0]['frame_ms_p95'],'candidate_p95_ms':rows[2]['frame_ms_p95'],'source_tail_frame_median_ms':float(np.median(sorted(rows[0]['frame_ms_samples'])[:3])),'candidate_tail_frame_median_ms':float(np.median(sorted(rows[2]['frame_ms_samples'])[:3])),'draw_call_delta':rows[2]['draw_calls']-rows[0]['draw_calls'],'native_primitives_delta':rows[2]['primitives']-rows[0]['primitives']}
 s['source_native_texture_payload_cost_bytes']=proof['source_texture_receipt']['trunk'][0]['unique_payload_bytes'];s['candidate_native_texture_payload_cost_bytes']=proof['candidate_texture_receipt']['trunk'][0]['unique_payload_bytes'];s['texture_payload_increase_bytes']=proof['native_texture_payload_increase_bytes']
 Image.fromarray((mask*255).astype(np.uint8)).save(r/f'a146-{dist}m-exact-bark-mask.png');scores.append(s)
result={'actual_native_technical_score':True,'manual_visual_review_required':True,'visual_accepted':False,'not_physical_Android_hardware_FPS':True,'scope':'Owner mask actual trunk surface only with untouched-background comparison. Texture payload cost is imported native image bytes incl mip, not whole process VRAM. No photoreal score from gradient.', 'views':scores}
(r/'a146-independent-native-score.json').write_text(json.dumps(result,indent=2)+'\n');print('A146_NATIVE_OWNER_MASK_SCORE_REVIEW_REQUIRED')
