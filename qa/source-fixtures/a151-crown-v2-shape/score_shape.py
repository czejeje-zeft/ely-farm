"""Actual one-owner shape diagnostic: strict technical restoration, independent measured visual gate; never final visual acceptance."""
import argparse,json,hashlib
from pathlib import Path
import numpy as np
from PIL import Image
P=argparse.ArgumentParser();P.add_argument('root',type=Path);args=P.parse_args();root=args.root
j=json.loads((root/'vegetation-gl-world.json').read_text());assert j['normal_new'] and j['actual_backend']=='gl_compatibility' and j['no_rain_replay'] and j['save_continue_not_retested'];assert j['exact_protected_state_restored'] and j['actual_unstaged_live_restore_verified'];assert j['initial_protected']==j['final_protected'];assert j['exact_asset']['eco_sha']=='9ae8a98e4093ba713706951bbb5648cc4631b6c110af5f752ca8e356238cd558' and j['exact_asset']['shape_sha']=='0a722a8f980dbf4e603b7c52b7de6416ebfbc11e80aa39c8ef1112303e9e038a';assert j['exact_asset']['shadow_proxy_unchanged'] and j['exact_asset']['runtime_source_light_uncorrected']
pre=j['unstaged_exact_clock_and_runtime_before_resume'];post=j['actual_unstaged_live_clock_receipt'];assert pre['runtime_sha256']==j['previsual_runtime_sha256'] and pre['clock']==j['previsual_actual_live_clock'] and pre['director_game_ms']==pre['clock']['elapsed_game_ms'] and pre['director_unmodified'];assert post['advanced_ms']>post['restored_ms']==pre['director_game_ms'] and post['director_game_ms']==post['advanced_ms'] and post['runtime_version']==5 and post['last_actual_receipt']['from_ms']>=post['restored_ms'] and post['last_actual_receipt']['to_ms']==post['advanced_ms'] and post['no_save']
assert set(j['shape_stages'])=={'clear','overcast'};assert len(j['capture_rows'])==16
CATS=['island6_leaf','island6_branch','island6_trunk']
def image(row):
 p=root/(row['id']+'.png');assert hashlib.sha256(p.read_bytes()).hexdigest()==row['png_sha256'];a=np.asarray(Image.open(p).convert('RGB'),dtype=float);assert a.shape==(700,1280,3);return a
def morphology(a,erosion=True,n=1):
 for _ in range(n):
  z=np.pad(a,1,constant_values=False);pieces=[z[y:y+a.shape[0],x:x+a.shape[1]] for y in range(3) for x in range(3)];a=np.logical_and.reduce(pieces) if erosion else np.logical_or.reduce(pieces)
 return a
def rgb_stats(x,m):
 if m.sum()<50:return {'pixels':int(m.sum()),'kind':'insufficient precise shared pixels'}
 v=x[m];Y=v@np.array([.2126,.7152,.0722]);S=(v.max(1)-v.min(1))/np.maximum(v.max(1),1)
 return {'pixels':int(m.sum()),'median_RGB':np.median(v,axis=0).tolist(),'median_sRGB_luma':float(np.median(Y)),'median_saturation':float(np.median(S))}
def iou(a,b):return float((a&b).sum()/max(1,int((a|b).sum())))
def masks(stage,key,ordinary):
 row=stage[key];im=image(row);sites=stage[key+'_palette'];allcats=[p['category'] for p in sites];cent=[];exclude=np.zeros(im.shape[:2],bool)
 for p in sites:
  x,y=p['pixel'];cal=im[y-2:y+3,x-2:x+3];med=np.median(cal.reshape(-1,3),axis=0);assert np.max(np.linalg.norm(cal-med,axis=2))<=5;cent.append(med);exclude[max(y-24,0):y+25,max(x-24,0):x+25]=True
 cent=np.asarray(cent);assert np.min(np.linalg.norm(cent[:,None,:]-cent[None,:,:]+np.eye(len(cent))[:,:,None]*1000,axis=2))>15
 ds=np.linalg.norm(im[:,:,None,:]-cent[None,None,:,:],axis=3);order=np.sort(ds,axis=2);cls=np.argmin(ds,axis=2);ret={}
 for c in CATS:
  k=allcats.index(c);guard=np.zeros(im.shape[:2],bool)
  for x1,y1,x2,y2 in stage[key+'_guard'][c]:guard[y1:y2,x1:x2]=True
  raw=(cls==k)&(ds[:,:,k]<=5)&((order[:,:,1]-order[:,:,0])>9)&guard&~exclude
  coincidence=np.linalg.norm(ordinary-cent[k],axis=2)<=5;raw&=~coincidence
  ret[c]={'raw':raw,'inner':morphology(raw),'centroid':cent[k].tolist()}
 return ret
out={'scope':'actual GL #6 same-source shape-only diagnostic; original near lighting uncorrected, original shade proxy unchanged, no production/photoreal/LOD acceptance','technical_restore_verified':True,'stages':{},'no_full_raster_identity_claim':'Frozen visual route has independently moving grass/fish/rain; use actual owner masks and stable context only.'}
for kind,d in j['shape_stages'].items():
 assert d['restored_exact_owner_materials_mesh_and_protected_state'] and d['status']=='complete_shape_diagnostic_only' and d['same_source_material_resources'] and d['shape_only_not_light_correction']
 A=image(d['A']);A2=image(d['A2']);B=image(d['B']);B2=image(d['B2']);R=image(d['restored']);assert all(d[k]['physical']==d['A']['physical'] for k in ['A2','B','B2','restored','A_owner','B_owner','restored_owner'])
 old={a['category']:a['material'] for a in d['original_materials']};assert len(old)==3 and all(a['material']==old[a['category']] for a in d['candidate_materials'])
 mA=masks(d,'A_owner',A);mB=masks(d,'B_owner',B);mR=masks(d,'restored_owner',R);stage_out={'owner_categories':{},'shape_gate_pass':False};passes=[]
 for c in CATS:
  a,b,r=[m[c]['raw'] for m in (mA,mB,mR)];ai,bi,ri=[m[c]['inner'] for m in (mA,mB,mR)];assert mA[c]['centroid']==mB[c]['centroid']==mR[c]['centroid'];baseline_stable=ai&ri&(np.abs(A-A2).max(2)<=3)&(np.abs(A-R).max(2)<=3);shared=baseline_stable&bi&(np.abs(B-B2).max(2)<=3)
  q={'baseline_raw':int(a.sum()),'candidate_raw':int(b.sum()),'restored_raw':int(r.sum()),'raw_ratio':float(b.sum()/max(1,int(a.sum()))),'baseline_eroded':int(ai.sum()),'candidate_eroded':int(bi.sum()),'restored_eroded':int(ri.sum()),'eroded_ratio':float(bi.sum()/max(1,int(ai.sum()))),'restore_raw_iou':iou(a,r),'restore_eroded_iou':iou(ai,ri),'baseline_stable_interior':int(baseline_stable.sum()),'common_stable_interior':int(shared.sum()),'original_shared_RGB':rgb_stats(A,shared),'candidate_shared_RGB':rgb_stats(B,shared),'restored_shared_RGB':rgb_stats(R,shared)}
  if shared.sum()>=50:q['shared_candidate_delta_rgb_p95']=float(np.percentile(np.abs(A-B).max(2)[shared],95))
  # Predeclared restoration and source support gates. Shape verdict is separate.
  restored=q['restore_raw_iou']>=.98 and q['restore_eroded_iou']>=.97 and q['baseline_stable_interior']>=50
  assert restored,(kind,c,q)
  stage_out['owner_categories'][c]=q
  if c=='island6_leaf':passes += [q['baseline_raw']>=10000,q['baseline_eroded']>=1000,q['raw_ratio']>=1.10,q['eroded_ratio']>=1.05]
 unionA=np.logical_or.reduce([mA[c]['raw'] for c in CATS]);unionB=np.logical_or.reduce([mB[c]['raw'] for c in CATS]);unionR=np.logical_or.reduce([mR[c]['raw'] for c in CATS]);stage_out['owner_total_ratio']=float(unionB.sum()/max(1,int(unionA.sum())));passes.append(stage_out['owner_total_ratio']>=.95)
 outside=~morphology(unionA|unionB|unionR,erosion=False,n=3);stable=outside&(np.abs(A-A2).max(2)<=3)&(np.abs(A-R).max(2)<=3)&(np.abs(B-B2).max(2)<=3);diff=np.abs(B-A).max(2)[stable];stage_out['stable_outside_owner']={'pixels':int(stable.sum()),'max_rgb_delta_p95':float(np.percentile(diff,95)) if len(diff) else None,'fraction_gt8':float((diff>8).mean()) if len(diff) else None,'note':'Temporal stability proxy, not a global pixel identity requirement/inferred material change.'};stage_out['shape_checks']=passes;stage_out['shape_gate_pass']=all(passes);out['stages'][kind]=stage_out
out['measured_shape_gate_pass']=all(d['shape_gate_pass'] for d in out['stages'].values());out['visual_acceptance_requires_independent_review']=True;out['production_acceptance']=False
(root/'crown-shape-score.json').write_text(json.dumps(out,indent=2)+'\n');print('CROWN_SHAPE_DIAGNOSTIC_MEASURED',json.dumps({'measured_shape_gate_pass':out['measured_shape_gate_pass'],'stages':{k:v['shape_gate_pass'] for k,v in out['stages'].items()}}))
