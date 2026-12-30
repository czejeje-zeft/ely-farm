import json,pathlib as P,sys,hashlib
import numpy as np
from PIL import Image
gl=P.Path(sys.argv[1]);rd=P.Path(sys.argv[2]);mode=sys.argv[3]
root=P.Path(__file__).parent;ref=json.loads((root.parent/'sky-rd-transfer/sky-source-receipt.json').read_text())
include_sha=hashlib.sha256((root/'native/sky_rd_analytic.gdshaderinc').read_bytes()).hexdigest()
src_sha='3e31234660d948271526e01f79a9eec137bf0d7d14b8ec8907728e6f29e99e1f'
def proof(p,renderer,mode):
 r=json.loads((p/'sky-proof.json').read_text());assert r['renderer']==r['device']['method']==renderer and r['mode']==mode and r['source_shader_sha256']==src_sha
 assert r['original_shader_untouched'] and r['source_sky_resource_restored'] and r['isolated_sky_not_moon_or_reflection_approval']
 assert r['analytic_display_pass_only'] and r['adapter_include_sha256']==include_sha and not r['viewport_use_hdr_2d'] and not r['viewport_transparent_bg'] and r['source_BCS_enabled'] and not r['source_glow_enabled']
 assert len(r['performance_wall_not_gpu_ms'])==3 and all(x['n']==24 for x in r['performance_wall_not_gpu_ms'])
 assert r['isolated_IBL_witness']['global_sun_restored'] and r['isolated_IBL_witness']['isolated_visible_owner_probe'] and r['isolated_IBL_witness']['source_reflection_source']==0
 assert r['device']['cpu_software_only'] and any(x in r['device']['adapter'].lower() for x in ['llvmpipe','lavapipe'])
 assert (renderer=='gl_compatibility' and r['device']['driver'].startswith('opengl3')) or (renderer=='mobile' and r['device']['driver']=='vulkan')
 assert len(r['rendered'])==6
 for row in r['rendered']:
  assert row['camera_transform']==ref['source_cameras'][row['camera']]
  assert row['nominal_local_unix']==ref['weather'][row['weather']]['nominal_local_unix']
  assert row['uniforms']['cloud_mix']==ref['weather'][row['weather']]['cloud_cover_pct']/100 and row['uniforms']['daylight']==ref['weather'][row['weather']]['daylight']
 assert set(r['source_texture_receipts'])=={'clear_panorama','cloudy_panorama','photo_clear','photo_sparse'}
 if mode=='diagnose':assert r['active_shader_sha256']==src_sha
 else:assert r['active_shader_sha256']!=src_sha
 return r
def im(p,n):
 a=np.array(Image.open(p/(n+'.png')).convert('RGB'),dtype=np.int16);assert a.shape==(720,1280,3)
 return a
def stats(a):
 d=a.reshape(-1,3);return {'mean_rgb':d.mean(0).tolist(),'median_rgb':np.median(d,axis=0).tolist(),'luma_mean':float(d.mean())}
def err(a,b):
 d=np.abs(a-b);return {'mae':float(d.mean()),'p95':float(np.quantile(d,.95)),'p99':float(np.quantile(d,.99)),'median_rgb_maxdiff':float(np.max(np.abs(np.median(a.reshape(-1,3),0)-np.median(b.reshape(-1,3),0))))}
def center(a):return a[296:424,576:704]
def cross_identity(a,b):
 assert a['source_texture_receipts']==b['source_texture_receipts'],'actual imported HDR texture fingerprint drift'
 assert a['rendered']==b['rendered'],'source actual weather/solar/camera/uniform/light drift'
 assert a['environment']==b['environment'],'source environment or Filmic exposure changed'
g=proof(gl,'gl_compatibility','diagnose');r=proof(rd,'mobile','diagnose');cross_identity(g,r)
assert g['constants']==r['constants'] and g['samples']==r['samples']
prior=[]
for t in ['cow','dorper']:
 a=im(gl,'clear-'+t)[:170].astype(np.uint8);e=ref['approved_gl_sky_roi'][t]
 tiles=a.reshape(10,17,16,80,3).mean((1,3));td=float(np.max(np.abs(tiles-np.array(e['tiles_10x16_mean_rgb']))))
 med=float(np.max(np.abs(np.median(a.reshape(-1,3),0)-e['median_rgb'])))
 mean=float(np.max(np.abs(a.reshape(-1,3).mean(0)-e['mean_rgb'])))
 exact=hashlib.sha256(a.tobytes()).hexdigest()==e['sha256']
 assert exact or (td<=1 and med<=.5 and mean<=.5),('approved GL sky reference drift',t,td,med,mean)
 prior.append({'camera':t,'exact_raw_roi_sha':exact,'max_tile_mean_error':td,'median_error':med,'mean_error':mean})
constants=[];samples=[]
for row in g['constants']:
 i=row['i'];n='constant-%d'%i;src=center(im(gl,n+'-original'));raw=center(im(rd,n+'-original'));fixed=center(im(rd,n+'-decoded'))
 before=err(src,raw);after=err(src,fixed)
 assert after['mae']<=2.5 and after['p99']<=4 and after['median_rgb_maxdiff']<=2,(n,before,after)
 constants.append({'input':row['source_rgb'],'gl':stats(src),'rd_raw':stats(raw),'rd_decoded':stats(fixed),'before':before,'after':after})
assert max(x['before']['mae'] for x in constants if x['input'][0]>=.18)>=10,'hypothesized legacy transfer gap not reproduced'
for item in g['samples']:
 key=item['key'];assert len(item['samples'])==2
 for i,c in enumerate(item['samples']):
  n='%s-%d-'%(key,i);row={'input':c,'donor':key}
  for p,data,renderer in [(gl,g,'gl'),(rd,r,'rd')]:
   mg=center(im(p,n+'managed-original'));raw=center(im(p,n+'raw-original'))
   e=err(mg,raw);assert e['mae']<=1.5 and e['p99']<=3,(key,i,renderer,'HDR source_color sampler drift',e)
   row[renderer+'_managed_raw_delta']=e
  src=center(im(gl,n+'managed-original'));raw=center(im(rd,n+'managed-original'));fixed=center(im(rd,n+'managed-decoded'))
  row['before']=err(src,raw);row['after']=err(src,fixed)
  assert row['after']['mae']<=3 and row['after']['p99']<=5 and row['after']['median_rgb_maxdiff']<=3,(key,i,row)
  samples.append(row)
weather=[]
for w in ['clear','overcast_wet','night']:
 for c in ['cow','dorper']:
  n=w+'-'+c;weather.append({'tag':n,'gl_original':stats(im(gl,n)),'rd_original':stats(im(rd,n)),'error_original':err(im(gl,n),im(rd,n))})
assert all(x['error_original']['mae']>=10 for x in weather if x['tag'].startswith('clear'))
result={'source_only':True,'prior_gl_reference':prior,'raw_HDR_mips_exact':True,'dynamic_weather_camera_light_exact':True,'constants':constants,'HDR_samples':samples,'weather':weather,'legacy_output_mechanism_verified':True}
if mode=='candidate':
 cand=P.Path(sys.argv[4]);a=proof(cand,'mobile','candidate');cross_identity(g,a)
 shader=P.Path('native/climate_sky_a121r2_photo_candidate.gdshader').read_text()
 suffix='COLOR=mix(night,day,daylight)+sunset+sun_component;'
 replacement='vec3 source_color_legacy=mix(night,day,daylight)+sunset+sun_component;\n    COLOR=source_color_legacy;\n    if(!AT_CUBEMAP_PASS&&!AT_HALF_RES_PASS&&!AT_QUARTER_RES_PASS) COLOR=legacy_display_rd(source_color_legacy);'
 assert shader.count(suffix)==1 and hashlib.sha256(shader.encode()).hexdigest()==src_sha
 expected=shader.replace('shader_type sky;','shader_type sky;\n#include "res://sky_rd_analytic.gdshaderinc"').replace(suffix,replacement)
 assert hashlib.sha256(expected.encode()).hexdigest()==a['active_shader_sha256']
 for row in weather:
  n=row['tag'];v=im(cand,n);source=im(gl,n);after=err(source,v);row['rd_decoded']=stats(v);row['error_decoded']=after
  assert after['mae']<=2.5 and after['p95']<=5 and after['median_rgb_maxdiff']<=3,(n,after)
  before=row['error_original']['mae']
  if before>5:assert after['mae']<=before*.2,(n,'insufficient matched source correction')
  else:assert after['mae']<=max(before+.5,2.5)
 # Smooth-neighbor contour witness, exact raw images (not a denoised image).
 for row in weather:
  src=im(gl,row['tag']);fix=im(cand,row['tag']);grad=[]
  for axis in [0,1]:
   ds=np.diff(src,axis=axis);df=np.diff(fix,axis=axis)
   smooth=np.abs(ds).max(2)<=2
   assert smooth.sum()>1000
   worst=np.abs(df-ds).max(2)[smooth]
   new=(np.abs(df).max(2)>3)&smooth
   gr={'axis':axis,'n':int(smooth.sum()),'new_steps_fraction':float(new.sum()/smooth.sum()),'source_smooth_gradient_error_p99':float(np.quantile(worst,.99))}
   assert gr['new_steps_fraction']<=.005 and gr['source_smooth_gradient_error_p99']<=3,(row['tag'],'visible contour witness',gr)
   grad.append(gr)
  row['gradient_banding_guard']=grad
 # Mobile physical cubemap reflection visible test. Same exact source IBL
 # input; only candidate background pass uses display transfer.
 assert r['isolated_IBL_witness']==a['isolated_IBL_witness'],'IBL witness source state drift'
 ibl=[]
 m0=im(rd,'ibl-marker');m1=im(cand,'ibl-marker');b0=im(rd,'ibl-reflection');b1=im(cand,'ibl-reflection')
 for i in range(2):
  def owner(z):
   x,y,k=z.transpose(2,0,1)
   return (x>200)&(y<70)&(k>200) if i==0 else (x<70)&(y>200)&(k>200)
  u,v=owner(m0),owner(m1);iou=float((u&v).sum()/(u|v).sum());mask=u&v
  assert mask.sum()>5000 and iou>=.999 and np.std(b0[mask])>5
  z=err(b0[mask],b1[mask]);assert z['mae']<=1 and z['p99']<=3,('physical IBL reflection changed',i,z)
  ibl.append({'roughness':[.15,.65][i],'owner_n':int(mask.sum()),'iou':iou,'reflection_delta':z})
 result['physical_IBL_visible_owner_preserved']=ibl
 times=[]
 for old,new in zip(r['performance_wall_not_gpu_ms'],a['performance_wall_not_gpu_ms']):
  assert old['weather']==new['weather'] and old['software_not_gpu'] and new['software_not_gpu']
  times.append({'weather':old['weather'],'source_median_ms':old['median_ms'],'candidate_median_ms':new['median_ms'],'ratio':new['median_ms']/old['median_ms'],'source_p95_ms':old['p95_ms'],'candidate_p95_ms':new['p95_ms']})
 result['same_cpu_software_timings_not_hardware']=times
 result['performance_hold']=any(t['ratio']>1.5 for t in times)
 result['RD_only_legacy_output_parity_candidate_pass']=True
 out=cand/'sky-transfer-score.json'
else:out=rd/'sky-transfer-score.json'
out.write_text(json.dumps(result,indent=2)+'\n')
print('A121R2_SKY_ANALYTIC_GATE_PASS',mode)
if mode=='candidate' and result['performance_hold']:
 raise SystemExit('HOLD: analytic shader software wall-time overhead >1.5x; no production readiness')
