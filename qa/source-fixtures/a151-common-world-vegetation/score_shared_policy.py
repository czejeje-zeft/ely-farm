"""Review actual same-source native full frames; no visual acceptance.
Requires same staged camera, actual owner masks A/C (not projected boxes),
same authoritative snapshot within each phase, actual restore.
"""
import argparse,hashlib,json
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import binary_erosion
p=argparse.ArgumentParser();p.add_argument('root',type=Path);p.add_argument('--out',default='shared-vegetation-policy-review.json');args=p.parse_args()
R=args.root
STAGES=['clear','overcast','moon-down']
ROLES=['cal2','cal3','island6_leaf','island6_branch','island6_trunk','island_mid_leaf','island_mid_branch','island_mid_trunk','island_far_6','island_far_other']
MINIMUM=['cal2','cal3','island6_leaf','island_mid_leaf','island_far_other']
def load_img(name):
 x=np.array(Image.open(R/(name+'.png')).convert('RGB'),dtype=np.int16)
 assert x.shape==(700,1280,3)
 return x
def masks(img,ref,meta):
 sites=meta['palette_sites']; names=[e['category'] for e in sites]
 center=[];exclude=np.zeros(img.shape[:2],bool)
 for e in sites:
  x,y=e['pixel'];cal=img[y-2:y+3,x-2:x+3]; med=np.median(cal.reshape(-1,3),axis=0)
  assert np.max(np.linalg.norm(cal-med,axis=2))<=5
  center.append(med);exclude[max(y-24,0):y+25,max(x-24,0):x+25]=1
 c=np.asarray(center); assert np.min(np.linalg.norm(c[:,None,:]-c[None,:,:]+np.eye(len(c))[:,:,None]*1000,axis=2))>15
 dis=np.linalg.norm(img[:,:,None,:]-c,axis=3);order=np.sort(dis,axis=2);idx=np.argmin(dis,axis=2)
 res={}
 for i,k in enumerate(names):
  bound=np.zeros(img.shape[:2],bool)
  for x1,y1,x2,y2 in meta['owner_projection_guard'].get(k,[]):bound[y1:y2,x1:x2]=1
  m=(idx==i)&(dis[:,:,i]<=5)&((order[:,:,1]-order[:,:,0])>9)&bound&~exclude
  coinc=np.linalg.norm(ref-c[i],axis=2)<=5
  res[k]=m&~coinc
 return res
def metrics(img,mask):
 a=img[mask]
 if len(a)<50:return {'count':len(a),'status':'insufficient stable owner support'}
 l=a@np.array([.2126,.7152,.0722]); hi=a.max(1);lo=a.min(1)
 return {'count':len(a),'luma_p10_p50_p90_p99':np.percentile(l,[10,50,90,99]).tolist(),'rgb_median':np.median(a,axis=0).tolist(),'saturation_median':float(np.median((hi-lo)/np.maximum(hi,1))),'bright_neutral_count':int(((l>=130)&((hi-lo)<=.15*np.maximum(hi,1))).sum())}
receipt={'policy':'held representative actual candidate, no whole-world/physical Android/photoreal claim','stages':{},'checks':{}}
world_digests={}
stable_by_stage={}
for s in STAGES:
 d=json.loads((R/(s+'-shared-vegetation-partial.json')).read_text())
 assert d['source_resources_and_actual_world_snapshot_restored'] and d['partial_status']=='complete_shared_policy_actual_candidate_only'
 snap=d['world_snapshot'];assert snap['schema']=='world_light_v1' and snap['authority']=='A121R2_A55_QA' and len(snap['fingerprint_sha256'])==64
 world_digests[s]=snap
 rows={r['id']:r for r in d['rows']}
 for name,r in rows.items():
  assert (R/(name+'.png')).exists() and hashlib.sha256((R/(name+'.png')).read_bytes()).hexdigest()==r['png_sha256']
 a=load_img(s+'-A');a2=load_img(s+'-A2');c=load_img(s+'-C-calibrated');ar=load_img(s+'-restored')
 am=masks(load_img(s+'-A-owner'),a,d['A_owner']);cm=masks(load_img(s+'-C-calibrated-owner'),c,d['C_owner'])
 # stable old/restored pixel support, same true owner ID in candidate; avoids
 # vegetation alpha edges and variable weather noise. Report raw support too.
 stable=(abs(a-a2).max(2)<=3)&(abs(a-ar).max(2)<=3)
 st={'snapshot':snap,'owners':{},'candidate_mode':d['C-calibrated'],'source_b_exists':s!='moon-down'}
 stable_by_stage[s]={}
 for k in ROLES:
  a0=am[k]; c0=cm[k]
  inter=a0&c0; union=a0|c0
  src=binary_erosion(a0,iterations=1);cand=binary_erosion(c0,iterations=1)
  valid=src&cand&stable
  stable_by_stage[s][k]=valid
  row={'raw_A':int(a0.sum()),'raw_C':int(c0.sum()),'raw_intersection':int(inter.sum()),'raw_union':int(union.sum()),'raw_owner_iou':float(inter.sum()/union.sum()) if union.any() else None,'stable_eroded_matched':int(valid.sum()),'A':metrics(a,valid),'C':metrics(c,valid),'restored':metrics(ar,valid)}
  if valid.sum()>=50:
   row['C_delta_max_rgb_p50_p95']=np.percentile(abs(c-a).max(2)[valid],[50,95]).tolist()
   row['restored_delta_max_rgb_p95']=float(np.percentile(abs(ar-a).max(2)[valid],95))
   if s!='moon-down':row['B_source']=metrics(load_img(s+'-B-source'),valid)
  st['owners'][k]=row
 receipt['stages'][s]=st
receipt['checks']['one_authority_per_stage']=len({x['snapshot_instance_id'] for x in world_digests.values()})==len(STAGES) and len({x['sample_id'] for x in world_digests.values()})==len(STAGES)
receipt['checks']['support_clear_overcast']=all(receipt['stages'][s]['owners'][k]['stable_eroded_matched']>=50 for s in STAGES[:2] for k in MINIMUM)
receipt['checks']['stable_owner_iou_diagnostic']=all(receipt['stages'][s]['owners'][k]['raw_owner_iou']>=.98 for s in STAGES[:2] for k in MINIMUM if receipt['stages'][s]['owners'][k]['raw_owner_iou'] is not None)
NIGHT_MINIMUM=['island6_leaf','island_mid_leaf','island_far_other']
receipt['checks']['moon_down_stable_representative_support']=all(receipt['stages']['moon-down']['owners'][k]['stable_eroded_matched']>=50 for k in NIGHT_MINIMUM)
receipt['checks']['moon_down_owner_iou_diagnostic']=all(receipt['stages']['moon-down']['owners'][k]['raw_owner_iou'] is not None and receipt['stages']['moon-down']['owners'][k]['raw_owner_iou']>=.98 for k in NIGHT_MINIMUM)
receipt['far_owner_scope']='Island02 representative aggregate only; pooled island_far_other does not establish per-instance, transition or whole-world equivalence.'
receipt['normal_accuracy']='HELD until separate actual same-native selected owner source-normal debug and independent CPU oracle witness; color A/B is not normal correctness.'

# Same actual visible source family but normals/occlusion distributions differ:
# report each tier's own same-pixel weather response; DO NOT force RGB equal.
response={}
for key in MINIMUM:
 common=stable_by_stage['clear'][key]&stable_by_stage['overcast'][key]&stable_by_stage['moon-down'][key]
 row={'actual_three_weather_stable_intersection':int(common.sum())}
 if common.sum()>=50:
  for variant in ['A','C-calibrated']:
   vs=[metrics(load_img(s+'-'+variant),common) for s in STAGES]
   row[variant]={'metrics':vs,'overcast_over_clear_median_luma':vs[1]['luma_p10_p50_p90_p99'][1]/max(vs[0]['luma_p10_p50_p90_p99'][1],1),'moon_down_over_clear_median_luma':vs[2]['luma_p10_p50_p90_p99'][1]/max(vs[0]['luma_p10_p50_p90_p99'][1],1)}
 response[key]=row
receipt['same_owner_weather_response']=response
receipt['must_review']='Actual native clear/overcast/night frames before/after with exact same exposure. Genuine source color not forced equal across distances; local highlights should remain subtle, no far night bright emission, and no shape/clipping regressions. Quantitative receipts not acceptance.'
(R/args.out).write_text(json.dumps(receipt,indent=2))
print(json.dumps(receipt['checks']))
