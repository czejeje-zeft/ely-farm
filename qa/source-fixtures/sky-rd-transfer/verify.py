import json,pathlib as P,sys,hashlib
import numpy as np
from PIL import Image
gl=P.Path(sys.argv[1]);rd=P.Path(sys.argv[2]);mode=sys.argv[3]
root=P.Path(__file__).parent;ref=json.loads((root/'sky-source-receipt.json').read_text())
src_sha='3e31234660d948271526e01f79a9eec137bf0d7d14b8ec8907728e6f29e99e1f'
def proof(p,renderer,mode):
 r=json.loads((p/'sky-proof.json').read_text());assert r['renderer']==r['device']['method']==renderer and r['mode']==mode and r['source_shader_sha256']==src_sha
 assert r['original_shader_untouched'] and r['source_sky_resource_restored'] and r['isolated_sky_not_moon_or_reflection_approval']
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
 replacement='vec3 source_color_legacy=mix(night,day,daylight)+sunset+sun_component;\n    COLOR=source_color_legacy*(source_color_legacy*(source_color_legacy*.305306011+.682171111)+.012522878);'
 assert shader.count(suffix)==1 and hashlib.sha256(shader.encode()).hexdigest()==src_sha
 assert hashlib.sha256(shader.replace(suffix,replacement).encode()).hexdigest()==a['active_shader_sha256']
 for row in weather:
  n=row['tag'];v=im(cand,n);source=im(gl,n);after=err(source,v);row['rd_decoded']=stats(v);row['error_decoded']=after
  assert after['mae']<=2.5 and after['p95']<=5 and after['median_rgb_maxdiff']<=3,(n,after)
  before=row['error_original']['mae']
  if before>5:assert after['mae']<=before*.2,(n,'insufficient matched source correction')
  else:assert after['mae']<=max(before+.5,2.5)
 result['RD_only_legacy_output_parity_candidate_pass']=True
 out=cand/'sky-transfer-score.json'
else:out=rd/'sky-transfer-score.json'
out.write_text(json.dumps(result,indent=2)+'\n')
print('A121R2_SKY_TRANSFER_GATE_PASS',mode)
