import pathlib as P, sys, json, hashlib
import numpy as np
from PIL import Image
out=P.Path(sys.argv[1]); ref=json.loads((P.Path(__file__).parent/'source-receipt.json').read_text()); proof=json.loads((out/'native-receipt.json').read_text())
assert proof['mode'] in ['baseline','factorial'] and proof['source_only'] and proof['renderer']=='gl_compatibility' and proof['engine']['major']==4 and proof['engine']['minor']==8 and proof['engine']['hash']=='6b1d9928daae3867beddb1110a99468b4b09cf34'
assert len(proof['rows'])==2
def im(tag):
 a=np.array(Image.open(out/(tag+'.png')).convert('RGB'));assert a.shape==(720,1280,3),a.shape
 return a
def stats(a):
 assert len(a)>0
 return {'mean_rgb':a.mean(0).tolist(),'median_rgb':np.median(a,axis=0).tolist(),'luma_p05_p50_p95_p99':np.quantile(a.mean(1),[.05,.5,.95,.99]).tolist(),'near_white_clip_n':int(np.all(a>240,axis=1).sum())}
def assert_close(a,b,lim,label):
 assert np.max(np.abs(np.array(a)-np.array(b)))<=lim,(label,a,b,lim)
def magenta(a):return (a[:,:,0]>200)&(a[:,:,1]<70)&(a[:,:,2]>200)
def calc_mask(origin,row):
 m=np.zeros(720*1280,dtype=bool)
 for start,n in row['mask_runs']:m[start:start+n]=True
 assert hashlib.sha256(np.packbits(m).tobytes()).hexdigest()==row['mask_sha256']
 m=m.reshape(720,1280)
 iou=(m&origin).sum()/(m|origin).sum()
 assert iou>=.99,('actual owner mask IoU',iou)
 assert abs(origin.sum()/m.sum()-1)<=.01
 return iou
def mask_color(a,k):
 r,g,b=a.transpose(2,0,1)
 if k==0:return (r>200)&(g<70)&(b>200)
 if k==1:return (r<70)&(g>200)&(b>200)
 return (r>200)&(g<100)&(b<70)
neutral=[]
neutral_owner=im('neutral-marker');cow_mask=magenta(im('cow-marker'))
for i,v in enumerate(ref['neutral']):
 m=mask_color(neutral_owner,i)
 m &= (np.abs(neutral_owner.astype(float)-im('cow-111')).max(2)>8)&(np.abs(im('neutral-lit').astype(float)-im('cow-111')).max(2)>2)
 # Restrict to actual calibration expected camera-local screen band: markers appear outside source cow.
 # magenta cow never projected into card corner in source.
 # The fixture background sky may be blue, but cyan marker threshold requires full G/B.
 assert int(m.sum())==v['owner_pixels'],(i,int(m.sum()),v['owner_pixels'])
 assert not (m&cow_mask).any()
 ls=stats(im('neutral-lit')[m]);us=stats(im('neutral-unshaded')[m])
 assert_close(ls['median_rgb'],v['lit']['median_rgb'],2,'neutral lit')
 assert_close(us['median_rgb'],v['unshaded']['median_rgb'],2,'neutral unshaded')
 neutral.append(dict(owner_n=int(m.sum()),lit=ls,unshaded=us))
rows=[]
for r in proof['rows']:
 tag=r['species']; actual=ref['rows'][tag]; assert r['source']['native_mesh_sha256']==actual['geometry_hash'] and r['restore_exact_resources'] and r['source']['source_material_properties_match']
 for k,v in r['source']['maps'].items():
  for key,val in v.items():assert actual['material']['maps'][k][key]==val
 marker=magenta(im(tag+'-marker'));iou=calc_mask(marker,actual)
 baseline=im(tag+'-111');restore=im(tag+'-restored');unlit=im(tag+'-unshaded')
 assert np.array_equal(baseline,restore),(tag,'baseline raster restore changed')
 o=actual['pixel_receipt'];ls=stats(baseline[marker]);us=stats(unlit[marker])
 assert_close(ls['mean_rgb'],o['lit_owner']['mean_rgb'],5,tag+' lit mean')
 assert_close(us['mean_rgb'],o['unshaded_owner']['mean_rgb'],3,tag+' unshaded mean')
 assert_close(ls['luma_p05_p50_p95_p99'],o['lit_owner']['luma_p05_p50_p95_p99'],7,tag+' lit quantiles')
 assert_close(us['luma_p05_p50_p95_p99'],o['unshaded_owner']['luma_p05_p50_p95_p99'],5,tag+' unshaded quantiles')
 assert abs(ls['near_white_clip_n']/marker.sum()-o['lit_clip_n']/o['owner_n'])<=.02,(tag,ls['near_white_clip_n'])
 assert us['near_white_clip_n']==o['unshaded_clip_n']==0
 white=(unlit.min(2)>=130)&(unlit.max(2)<=230)&marker
 states={}
 for key,values in r['lighting_states'].items():
  if key in ['direct_spec_only','reflection_only']:
   a=d=True;s=False
  else:
   assert len(key)==3 and set(key)<={'0','1'}
   a,d,s=[x=='1' for x in key]
  assert abs(values['ambient']-(ref['environment']['ambient_light_energy'] if a else 0))<1e-6
  assert abs(values['direct']-(ref['sun']['properties']['light_energy'] if d else 0))<1e-6
  assert values['direct_specular']==(1 if s or key=='direct_spec_only' else 0)
  assert values['reflection_source']==(0 if s or key=='reflection_only' else 1)
  f=im(tag+'-'+key)
  delta=np.abs(f.astype(float)-baseline)
  states[key]={'owner':stats(f[marker]),'source_unshaded_white':stats(f[white]),'change_mean_abs':float(delta[marker].mean())}
 if proof['mode']=='factorial':
  assert set(states)=={'000','001','010','011','100','101','110','111','direct_spec_only','reflection_only'}
 else:assert set(states)=={'111'}
 rows.append({'species':tag,'owner_iou':iou,'owner_pixels':int(marker.sum()),'lit':ls,'unshaded':us,'same_pose_source_white':int(white.sum()),'states':states,'restore_raster_exact':True})
result={'same_source_baseline_verified':True,'neutral_reference_verified':True,'mode':proof['mode'],'rows':rows,'neutral':neutral}
(out/'factorial-pixel-receipt.json').write_text(json.dumps(result,indent=2)+'\n')
print('LIVESTOCK_TINY_FACTORIAL_PIXEL_PASS',proof['mode'],[(r['species'],r['owner_iou'],r['lit']['near_white_clip_n']) for r in rows])
