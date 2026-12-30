import sys,json,pathlib as P,hashlib
import numpy as np
from PIL import Image
gl=P.Path(sys.argv[1]);rd=P.Path(sys.argv[2]);ref=json.loads((P.Path(__file__).parents[1]/'livestock-light-factorial/source-receipt.json').read_text())
def load(p,n):return json.loads((p/n).read_text())
def im(p,n):
 a=np.array(Image.open(p/(n+'.png')).convert('RGB'),dtype=np.int16);assert a.shape==(720,1280,3)
 return a
def mask(a,k=0):
 r,g,b=a.transpose(2,0,1)
 return [(r>200)&(g<70)&(b>200),(r<70)&(g>200)&(b>200),(r>200)&(g<100)&(b<70)][k]
def stats(a):
 return dict(n=int(len(a)),mean_rgb=a.mean(0).tolist(),median_rgb=np.median(a,axis=0).tolist(),near_white_clip_n=int((a.min(1)>240).sum()),luma_quantiles=np.quantile(a.mean(1),[.05,.5,.95,.99]).tolist())
def delta(a,b):
 d=np.abs(a-b);return dict(mean_abs=float(d.mean()),p99_abs=float(np.quantile(d,.99)))
def shadowproj(p,control):
 c=control['cast_shadow_witness'];assert c['source_only'] and c['actual_source_sun_shadow_restored'] and c['receiver_normal_dot_sun']>.99999 and c['receiver_casts_no_shadow']
 for k,expected in [('actual_on',True),('actual_off',False)]:
  s=c[k];assert s['shadow_enabled']==expected and abs(s['ambient'])<1e-6 and abs(s['direct']-.622542321681976)<1e-6 and s['direct_specular']==0 and s['reflection_source']==1
 m=mask(im(p,'cast-witness-marker'));assert m.sum()>10000
 on,off,re=[im(p,'cast-witness-'+x) for x in ['shadow-on','shadow-off','restored']]
 assert np.array_equal(on,re),'cast witness exact restore'
 gain=(off-on).mean(2);shadow=m&(gain>30);unchanged=m&(np.abs(off-on).max(2)<=3)
 result={'receiver_n':int(m.sum()),'visible_shadow_pixels':int(shadow.sum()),'unchanged_pixels':int(unchanged.sum()),'mean_shadow_luma_reduction':float(gain[shadow].mean()) if shadow.any() else 0}
 assert result['visible_shadow_pixels']>=300 and result['unchanged_pixels']>=5000,result
 return result
def controls(p,expected):
 r=load(p,'shadow-control-receipt.json');n=load(p,'native-receipt.json');t=load(p,'runtime-adapter-timing.json')
 adapter=t['device'];assert n['renderer']==adapter['method']==expected and adapter['software_only'] and ('llvmpipe' in adapter['adapter'].lower() or 'lavapipe' in adapter['adapter'].lower())
 assert adapter['driver']=='vulkan' if expected=='mobile' else adapter['driver'].startswith('opengl3')
 assert set(x['tag'] for x in t['rows'])=={'cow-111','dorper-111','cards-on-110'} and all(x['n']==24 and len(x['raw_frame_wall_ms'])==24 for x in t['rows'])
 c=r['card_control'];assert c['unobstructed'] and c['all_owner_lighting_controls_restored'] and r['source_only']
 a=im(p,'cards-marker');black=im(p,'cards-on-000');cards=[]
 assert np.array_equal(im(p,'cards-on-110'),im(p,'cards-restored-110'))
 for i,x in enumerate(c['inputs']):
  assert x['normal_dot_sun']>.99999 and x['no_shadow_caster'] and x['no_gi'] and x['srgb8']==[118,188,243][i] and x['texture_sha']==hashlib.sha256(bytes([x['srgb8']])*48).hexdigest()
  m=mask(a,i)&(np.abs(a-black).max(2)>8);assert 5000<=m.sum()<=7500
  states={};splits={}
  for k in ['000','100','010','110']:
   for sh in ['on','off']:
    x=c['probes'][sh+'-'+k]
    assert x['shadow_enabled']==(sh=='on') and abs(x['ambient']-(.370000004768372 if k[0]=='1' else 0))<1e-6 and abs(x['direct']-(.622542321681976 if k[1]=='1' else 0))<1e-6 and x['direct_specular']==0 and x['reflection_source']==1
    states[sh+'-'+k]=stats(im(p,'cards-'+sh+'-'+k)[m])
   splits[k]=delta(im(p,'cards-on-'+k)[m],im(p,'cards-off-'+k)[m])
  for k in ['000','100','010']:assert splits[k]['mean_abs']<=1.5 and splits[k]['p99_abs']<=3,(expected,i,k,splits[k])
  u=stats(im(p,'cards-unshaded')[m]);assert np.max(np.abs(np.array(u['median_rgb'])-[152,220,254][i]))<=5,(expected,i,u)
  if expected=='mobile':assert splits['110']['mean_abs']<=2 and splits['110']['p99_abs']<=3,(expected,i,splits['110'])
  cards.append({'owner_n':int(m.sum()),'states':states,'on_off_deltas':splits,'unshaded':u})
 # Actual source camera neutral controls, independent of new direct-facing cards.
 cmarkers=im(p,'neutral-marker');source=im(p,'cow-111');lit=im(p,'neutral-lit');unlit=im(p,'neutral-unshaded')
 neutral=[]
 for i in range(3):
  nm=mask(cmarkers,i)&(np.abs(cmarkers-source).max(2)>8)&(np.abs(lit-source).max(2)>2)
  assert 0==int((nm&mask(im(p,'cow-marker'))).sum()) and abs(int(nm.sum())-4422)<=44
  neutral.append({'owner':int(nm.sum()),'lit':stats(lit[nm]),'unshaded':stats(unlit[nm])})
 # Source masks/geometry/material native fingerprints unchanged across drivers;
 # lighting response may differ by design.
 rows=[]
 for x in n['rows']:
  tag=x['species'];e=ref['rows'][tag];assert x['restore_exact_resources'] and x['camera']==e['camera']
  assert x['source']['native_mesh_sha256']==e['geometry_hash'] and x['source']['source_material_properties_match']
  for k,row in x['source']['maps'].items():
   for field,val in row.items():assert e['material']['maps'][k][field]==val
  m=mask(im(p,tag+'-marker'));old=np.zeros(720*1280,dtype=bool)
  for start,n in e['mask_runs']:old[start:start+n]=True
  assert hashlib.sha256(np.packbits(old).tobytes()).hexdigest()==e['mask_sha256'];old=old.reshape(720,1280)
  iou=(old&m).sum()/(old|m).sum();assert iou>=.99,(expected,tag,iou)
  lit=im(p,tag+'-111');u=im(p,tag+'-unshaded');assert np.array_equal(lit,im(p,tag+'-restored'))
  ls=stats(lit[m]);us=stats(u[m]);assert us['near_white_clip_n']==0
  assert np.max(np.abs(np.array(us['mean_rgb'])-e['pixel_receipt']['unshaded_owner']['mean_rgb']))<=5,(expected,tag,'unshaded source drift')
  dark=m&(u.max(2)<=80);white=m&(u.min(2)>=130)&(u.max(2)<=230)
  rows.append({'species':tag,'owner_n':int(m.sum()),'source_mask_iou':iou,'lit':ls,'unshaded':us,'source_dark':stats(lit[dark]),'source_white':stats(lit[white]),'native_shadow_off':stats(im(p,tag+'-off-111')[m])})
 return {'adapter':adapter,'timing':t['rows'],'cards':cards,'neutral':neutral,'animals':rows,'visible_cast_shadow':shadowproj(p,c)}
a=controls(gl,'gl_compatibility');b=controls(rd,'mobile')
# A true mobile physical-shadow single-pass mechanism: separate source card
# levels remain distinguishable without selectively turning off shadow casting.
g=a['cards'];m=b['cards'];assert g[1]['states']['on-110']['near_white_clip_n']==g[1]['owner_n']
assert m[1]['states']['on-110']['near_white_clip_n']==0
l=[np.mean(c['states']['on-110']['median_rgb']) for c in m];assert l[1]-l[0]>=15 and l[2]-l[1]>=15,l
out={'source_only_software_device_not_android':True,'same_source_renderer_witness_pass':True,'compatibility':a,'mobile':b}
(rd/'renderer-cross-witness.json').write_text(json.dumps(out,indent=2)+'\n')
print('MOBILE_NATIVE_SHADOWED_SINGLE_PASS_WITNESS',l,'cast shadow pixels',b['visible_cast_shadow']['visible_shadow_pixels'],'same source only')
