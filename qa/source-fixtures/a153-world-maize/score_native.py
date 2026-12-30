import argparse,pathlib,json,hashlib,numpy as np
from PIL import Image
p=argparse.ArgumentParser();p.add_argument('--out',type=pathlib.Path,required=True);p.add_argument('--accepted-terrain',type=pathlib.Path,required=True);a=p.parse_args()
load=lambda n:json.loads((a.out/n).read_text());sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
r=load('a153-maize-proof.json');restore=load('a153-restoration.json');assert r['actual_world'] and r['qa_only'] and r['source_restored'] and all(restore['flags'].values())
owner=load('a153-owner-preflight.json');assert owner['ok'] and owner['actual_world'] and owner['actual_triangles']==13936 and owner['canonical_row_matches']==1 and len(owner['canonical_sites'])==2 and owner['shader_path']=='res://crop_a54_leaf.gdshader' and owner['shader_file_sha256']==owner['shader_code_sha256']==owner['expected_shader_sha256'];assert r['accepted_terrain_receipt_sha256']==sha(a.accepted_terrain) and r['exact_near_triangles']==13936
assert r['source']['textures']==r['control']['textures'] and r['source']['textures']['normal_map']==r['candidate']['textures']['normal_map'] and r['source']['shader_sha']==r['candidate']['shader_sha'] and r['control']['shader_sha']!=r['source']['shader_sha']
assert r['source']['field_value']==r['candidate']['field_value'] and r['source']['field_saturation']==r['candidate']['field_saturation']
rows=[]
for view in r['views']:
 d=int(view['distance_m']);assert d in (2,6) and abs(view['measured_distance']-d)<.002 and view['forced_near_diagnostic']
 shots=view['views'];assert len(shots)==4 and all(x['camera']==shots[0]['camera'] and x['clock']==shots[0]['clock'] and x['size']==[1280,700] and x['frames_observed']>=4 for x in shots)
 files={mode:a.out/f'a153-{d}m-{mode}.png' for mode in ['original','mask','control','candidate']}
 ims={k:np.asarray(Image.open(v).convert('RGB'),dtype=np.int16) for k,v in files.items()}
 assert all(x.shape==(700,1280,3) for x in ims.values())
 m=(ims['mask'][:,:,0]>180)&(ims['mask'][:,:,2]>180)&(ims['mask'][:,:,1]<70)
 count=int(m.sum());assert count>=(6000 if d==2 else 1500),('insufficient source owner mask',d,count)
 changes={}
 for x,y in [('original','control'),('original','candidate')]:
  dif=np.abs(ims[x]-ims[y]).mean(2)
  changes[x+'-'+y]={'owner_mae':float(dif[m].mean()),'owner_fraction_gt8':float((dif[m]>8).mean()),'outside_owner_mae':float(dif[~m].mean()),'rgb_median_before':np.median(ims[x][m],axis=0).tolist(),'rgb_median_after':np.median(ims[y][m],axis=0).tolist()}
 rows.append({'distance':d,'owner_pixels':count,'changes':changes,'png_sha':{k:sha(v) for k,v in files.items()},'visual_review_required':True})
assert {x['distance'] for x in rows}=={2,6}
(a.out/'a153-owner-score.json').write_text(json.dumps({'actual_source_owner_only':True,'not_photoreal_acceptance':True,'background_crop_wind_may_vary':True,'rows':rows},indent=2)+'\n')
print('A153_NATIVE_OWNER_MASK_SCORE_REVIEW_REQUIRED')
