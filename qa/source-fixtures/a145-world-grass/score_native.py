"""Independent native raw-pixel and technical gate; no visual acceptance automation."""
import argparse, hashlib, json
from pathlib import Path
from PIL import Image,ImageDraw
import numpy as np
p=argparse.ArgumentParser();p.add_argument('--out',type=Path,required=True);p.add_argument('--accepted-terrain',type=Path,required=True);args=p.parse_args();root=args.out
sha=lambda x:hashlib.sha256(x.read_bytes()).hexdigest()
pair=json.loads((root/'a145-grass-pair-proof.json').read_text());parent=json.loads((root/'proof.json').read_text())
assert pair['actual_world'] and pair['qa_only'] and pair['original_grass_restored'] and pair['candidate_visual_acceptance_pending']
assert pair['accepted_terrain_receipt_sha256']==sha(args.accepted_terrain)
assert parent['actual_world'] and parent['physical_preserved'] and parent['geometry_preserved'] and parent['a55_preserved'] and parent['camera_parity'] and parent['source_material_restored'] and parent['probe_update_restored']
assert [v['distance_m'] for v in pair['views']]==[2,6]
def metrics(a,b,mask):
    d=np.abs(a.astype(float)-b.astype(float)).mean(axis=2)
    a_y=a@np.array([.2126,.7152,.0722]);b_y=b@np.array([.2126,.7152,.0722])
    # Local image-derived texture edge proxy (not grass semantics).
    gradient=lambda im:np.mean(np.abs(np.diff(im,axis=0))[mask[:-1,:]&mask[1:,:]])+np.mean(np.abs(np.diff(im,axis=1))[mask[:,:-1]&mask[:,1:]])
    return {'roi_pixels':int(mask.sum()),'mean_rgb_abs_delta_8bit':float(d[mask].mean()),'changed_8bit_gt_4_fraction':float((d[mask]>4).mean()),'luma_median_before':float(np.median(a_y[mask])),'luma_median_after':float(np.median(b_y[mask])),'local_gradient_before':float(gradient(a_y)),'local_gradient_after':float(gradient(b_y))}
scores=[]
for row in pair['views']:
    dist=row['distance_m']; assert abs(row['actual_distance_m']-dist)<.001
    assert row['target_site_tier']==0 if dist==2 else row['target_site_tier']>0
    captures=row['captures'];assert len(captures)==3
    tags=[f'a145-{dist}m-{x}' for x in ['source-original','a57-contact-control','candidate-contact']]
    shots=[r['shot'] for r in captures];assert [s['tag'] for s in shots]==tags
    assert all(s['camera']==shots[0]['camera'] and s['clock']==shots[0]['clock'] and s['size']==shots[0]['size'] and s['msaa_3d']==0 and s['frames_observed']>=4 for s in shots)
    assert all(r['grass']['fixed']==row['fixed'] for r in captures)
    assert all(x['triangle_budget']==x['original_triangles']==9240 for r in captures for x in r['grass']['rows'])
    for r in captures[1:]:
      assert r['root_evidence']['contact']['ok']
      if dist==2:assert r['root_evidence']['actual_physical_rays']['ok']
    paths=[root/f'{tag}.png' for tag in tags]
    ims=[Image.open(path).convert('RGB') for path in paths]
    assert all(list(im.size)==shots[0]['size'] for im in ims)
    roi=Image.new('L',ims[0].size);draw=ImageDraw.Draw(roi);draw.polygon([tuple(q) for q in row['roi_polygon_pixels']],fill=255)
    mask=np.asarray(roi)>0
    assert mask.sum()>100
    data=[np.asarray(im) for im in ims]
    perf=[{'tag':s['tag'],'draw_calls':s['draw_calls'],'primitives':s['primitives'],'p95_ms':s['frame_ms_p95'],'raw_samples_ms':s['frame_ms_samples']} for s in shots]
    control,candidate=perf[1:]
    frame_ratio=candidate['p95_ms']/control['p95_ms']
    budget={'draw_calls_delta':candidate['draw_calls']-control['draw_calls'],'primitives_delta':candidate['primitives']-control['primitives'],'frame_p95_ratio':frame_ratio,'draw_call_budget_ok':candidate['draw_calls']<=control['draw_calls']+2,'primitive_budget_ok':candidate['primitives']<=control['primitives']*1.001,'sw_frame_budget_proxy_ok':frame_ratio<=1.20,'not_android_or_hardware_fps':True}
    scores.append({'distance_m':dist,'target_site_tier':row['target_site_tier'],'raw_files':{path.name:sha(path) for path in paths},'source_vs_contact_control':metrics(data[0],data[1],mask),'fixed_material_control_vs_candidate':metrics(data[1],data[2],mask),'performance':perf,'budget':budget})
res={'actual_native_technical_score':True,'manual_visual_review_required':True,'candidate_visual_accepted':False,'notes':'Luma/edge/pixel delta is not a photorealism score. Review source/control/candidate raw frames at native 1:1 in ROI and full image. Review target at 6m for LOD/popping; foreground may differ because actual nearby grass uses near candidate. Software p95 is bounded diagnostic only, not hardware FPS. Terrain technical parent proof must pass separately.','views':scores}
(root/'a145-independent-native-score.json').write_text(json.dumps(res,indent=2)+'\n')
print('A145_NATIVE_INDEPENDENT_SCORE_REVIEW_REQUIRED')
