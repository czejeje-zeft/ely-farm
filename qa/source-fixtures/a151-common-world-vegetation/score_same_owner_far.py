"""Single actual clear same-owner source Eco vs far view1. Not acceptance."""
import argparse,hashlib,json
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import binary_erosion
p=argparse.ArgumentParser();p.add_argument('root',type=Path);p.add_argument('--stage',choices=['clear','overcast'],default='clear');a=p.parse_args();r=a.root;stage=a.stage
j=json.loads((r/(stage+'-shared-vegetation-partial.json')).read_text());d=j[stage+'_same_owner_source'];assert d['same_world_and_owner_exact_restored'] and d['all_other_tree_owners_exact'] and d['physics_authority_same'];assert d['normal_oracle_verified'] is False and d['phase']==stage
assert (d['historical_source_index'],d['historical_nominal_local_unix'],d['historical_cloud_pct'])==((29771,1811244600,13.5) if stage=='clear' else (29199,1809183600,94.0))
rows={x['id']:x for x in d['rows']};rows[d['card_lit_row']['id']]=d['card_lit_row']
for k in ['card_mask','eco_mask','mid_mask']:rows[d[k]['row']['id']]=d[k]['row'];assert d[k]['before_after_exact']
for k in ['card_unlit','eco_unlit','mid_unlit']:assert d[k]['row']==rows[d[k]['row']['id']] and d[k]['unlit_exact_diagnostic_restore']
for k,x in rows.items():assert hashlib.sha256((r/(k+'.png')).read_bytes()).hexdigest()==x['png_sha256'] and x['physical']==d['card_lit_row']['physical'];assert x['size']==[1280,700]
def img(k):
 a=np.array(Image.open(r/(k+'.png')).convert('RGB'),dtype=np.int16);assert a.shape==(700,1280,3);return a
def palette(i,sites):
 centers=[];exclude=np.zeros(i.shape[:2],bool)
 for s in sites:
  x,y=s['pixel'];cal=i[y-2:y+3,x-2:x+3];med=np.median(cal.reshape(-1,3),axis=0);assert np.max(np.linalg.norm(cal-med,axis=2))<=5
  centers.append(med);exclude[max(0,y-24):y+25,max(0,x-24):x+25]=1
 c=np.asarray(centers);assert np.min(np.linalg.norm(c[:,None,:]-c[None,:,:]+np.eye(len(c))[:,:,None]*1000,axis=2))>15
 return c,exclude
def owner_mask(mask_i,ref,meta,roles):
 sites=meta['palette_sites'];center,exclude=palette(mask_i,sites);dist=np.linalg.norm(mask_i[:,:,None,:]-center,axis=3);srt=np.sort(dist,axis=2);ci=np.argmin(dist,axis=2);m={}
 for n,e in enumerate(sites):
  key=e['category'];
  if key not in roles:continue
  bound=np.zeros(mask_i.shape[:2],bool)
  for x1,y1,x2,y2 in meta['owner_projection_guard'].get(key,[]):bound[y1:y2,x1:x2]=1
  coinc=np.linalg.norm(ref-center[n],axis=2)<=5
  m[key]=(ci==n)&(dist[:,:,n]<=5)&((srt[:,:,1]-srt[:,:,0])>9)&bound&~exclude&~coinc
 return m,center,exclude
def metrics(i,m):
 x=i[m];ret={'count':int(len(x))}
 if len(x)<50:return {**ret,'status':'insufficient support'}
 lum=x@[.2126,.7152,.0722];hi=x.max(1);lo=x.min(1)
 return {**ret,'encoded_luma_p10_p50_p90_p99':np.percentile(lum,[10,50,90,99]).tolist(),'rgb_median':np.median(x,axis=0).tolist(),'sat_median':float(np.median((hi-lo)/np.maximum(hi,1))),'bright_neutral_count':int(((lum>=130)&((hi-lo)<=.15*np.maximum(hi,1))).sum())}
C=img(stage+'-B-source');E=img(stage+'-same-owner-eco-lit');R=img(stage+'-same-owner-card-restored');CU=img(stage+'-same-owner-card-unlit');EU=img(stage+'-same-owner-eco-unlit');A=img(stage+'-A');A2=img(stage+'-A2');M=img(stage+'-same-owner-mid-lit');MU=img(stage+'-same-owner-mid-unlit')
cm,cpc,x1=owner_mask(img(stage+'-same-owner-card-mask'),C,d['card_mask'],['island_far_other']);em,epc,x2=owner_mask(img(stage+'-same-owner-eco-mask'),E,d['eco_mask'],['island_near_leaf','island_near_branch','island_near_trunk'])
mm,mpc,x5=owner_mask(img(stage+'-same-owner-mid-mask'),M,d['mid_mask'],['island_mid_leaf','island_mid_branch','island_mid_trunk'])
c=cm['island_far_other'];e=np.logical_or.reduce(list(em.values()));m=np.logical_or.reduce(list(mm.values()));cup,x3=palette(CU,d['card_unlit']['palette_sites']);eup,x4=palette(EU,d['eco_unlit']['palette_sites']);mup,x6=palette(MU,d['mid_unlit']['palette_sites']);assert list(d['card_unlit']['palette_sites'])==list(d['eco_unlit']['palette_sites'])==list(d['mid_unlit']['palette_sites']);exclude=x1|x2|x3|x4|x5|x6
# Exact captured palette readings only; a mismatch is reported, never hidden.
cal={'card_marker_color_samples':cpc.tolist(),'eco_marker_color_samples':epc.tolist(),'card_unlit_color_samples':cup.tolist(),'eco_unlit_color_samples':eup.tolist(),'max_marker_vs_unlit_rgb':float(max(abs(cpc-cup).max(),abs(epc-eup).max())),'max_card_vs_eco_unlit_rgb':float(abs(cup-eup).max())}
stable_a=(abs(A-A2).max(2)<=3);stable_b=(abs(C-R).max(2)<=3);cs=binary_erosion(c,iterations=1)&stable_a&stable_b&~exclude;es=binary_erosion(e,iterations=1)&stable_a&stable_b&~exclude;inter=cs&es;ms=binary_erosion(m,iterations=1)&stable_a&stable_b&~exclude;mi=ms&es
report={'scope':'Actual single same-source owner same-world view1 card vs Eco projection. Encoded native unlit output, not calibrated physical reflectance/radiance. Different projections are not same surface correspondence. Native normals and NdotL unverified, no visual or physical acceptance.','same_owner':d['owner']['root'],'same_snapshot':d['snapshot'],'raw_masks':{'card':int(c.sum()),'eco':int(e.sum()),'intersection':int((c&e).sum()),'union':int((c|e).sum()),'iou':float((c&e).sum()/max((c|e).sum(),1))},'palette':cal,'stable_eroded_card':int(cs.sum()),'stable_eroded_eco':int(es.sum()),'stable_eroded_intersection':int(inter.sum()),'card_lit_own':metrics(C,cs),'card_unlit_own':metrics(CU,cs),'eco_lit_own':metrics(E,es),'eco_unlit_own':metrics(EU,es),'card_lit_overlap':metrics(C,inter),'card_unlit_overlap':metrics(CU,inter),'eco_lit_overlap':metrics(E,inter),'eco_unlit_overlap':metrics(EU,inter),'eco_roles':{},'source_mesh_shadow_proxy_colliders_unchanged':True,'restored_exact_owner':True,'physical_acceptance_held':True,'visual_acceptance':False}
for k,mask in em.items():
 sel=binary_erosion(mask,iterations=1)&stable_a&stable_b&~exclude;report['eco_roles'][k]={'lit':metrics(E,sel),'unlit':metrics(EU,sel)}
def box(mask):
 y,x=np.where(mask)
 if not len(x):return {'count':0,'bbox':None,'visible_fraction':0.}
 return {'count':int(len(x)),'bbox':[int(x.min()),int(y.min()),int(x.max()+1),int(y.max()+1)],'visible_width_px':int(x.max()-x.min()+1),'visible_height_px':int(y.max()-y.min()+1),'visible_fraction':float(len(x)/mask.size),'touches_raster_edge':bool(x.min()==0 or y.min()==0 or x.max()==mask.shape[1]-1 or y.max()==mask.shape[0]-1)}
def cost(key):
 x=d[key];assert x['frame_count']==7 and x['warmup_frames']==2 and len(x['native_GL_repeated_samples'])==7
 rows=x['native_GL_repeated_samples'];assert all(float(i['frame_wall_ms'])>0 for i in rows)
 return {'adapter':x['adapter'],'sample_count':7,'frame_wall_ms_p50_p95':np.percentile([i['frame_wall_ms'] for i in rows],[50,95]).tolist(),'draw_calls_p50_p95':np.percentile([i['draw_calls'] for i in rows],[50,95]).tolist(),'primitives_p50_p95':np.percentile([i['primitives'] for i in rows],[50,95]).tolist(),'fps_p50':float(np.median([i['fps'] for i in rows])),'video_bytes_peak':int(max(i['video_bytes'] for i in rows)),'process_s_p50_p95':np.percentile([i['process_s'] for i in rows],[50,95]).tolist(),'gpu_cpu_split_unavailable':True,'physical_android_unmeasured':True,'raw':rows}
assert d['lod_eligibility']['tier']=='eco' and not d['lod_eligibility']['production_accepted'] and d['mid_candidate_only']
assert d['exact_source_triangles']=={'eco':108520,'mid':53903,'card':2}
report['mid_vs_eco']={'scope':'same actual owner same source class material policy, visibility-only MID candidate, view clipped/overlap only; no automatic qualification','exact_source_triangles':d['exact_source_triangles'],'projected_bounds':{'eco':d['source_projected_bounds'],'mid':d['mid_projected_bounds'],'card':d['card_projected_bounds']},'actual_source_view_angle_error_deg':d['actual_source_view_angle_error_deg'],'lod_contexts':d['lod_contexts'],'native_owner_masks':{'card':box(c),'eco':box(e),'mid':box(m),'mid_eco_iou':float((m&e).sum()/max((m|e).sum(),1)),'mid_eco_overlap':int((m&e).sum()),'mid_eco_union':int((m|e).sum())},'stable_eroded_mid':int(ms.sum()),'stable_eroded_eco':int(es.sum()),'stable_eroded_mid_eco_intersection':int(mi.sum()),'mid_lit_own':metrics(M,ms),'mid_unlit_own':metrics(MU,ms),'mid_lit_overlap':metrics(M,mi),'mid_unlit_overlap':metrics(MU,mi),'eco_lit_overlap':metrics(E,mi),'eco_unlit_overlap':metrics(EU,mi),'mid_roles':{},'native_cost':{k:cost(k+'_native_cost') for k in ['card','eco','mid']},'native_palette_max_mid_eco_unlit_rgb':float(abs(mup-eup).max()),'native_palette_max_mid_marker_unlit_rgb':float(abs(mpc-mup).max()),'candidate_auto_qualified':False,'lowest_independently_qualified_geometry_tier':'held','exact_reference_fallback_when_unqualified':d['lod_eligibility'],'normal_oracle_verified':False,'physical_android_unmeasured':True}
for k,mask in mm.items():
 sel=binary_erosion(mask,iterations=1)&stable_a&stable_b&~exclude;report['mid_vs_eco']['mid_roles'][k]={'lit':metrics(M,sel),'unlit':metrics(MU,sel)}
report['pixel_restore_p95_max_rgb']=float(np.percentile(abs(C-R).max(2)[c&~exclude],95)) if (c&~exclude).any() else None
(r/(stage+'-same-owner-source-score.json')).write_text(json.dumps(report,indent=2));print('SAME_OWNER_DIAGNOSTIC_RAW_REPORT_ONLY',report['raw_masks'],report['stable_eroded_intersection'])
