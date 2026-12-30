"""Independent raw raster and native control proof; no photo or world acceptance."""
import hashlib,json,pathlib,sys
import numpy as np
from PIL import Image
p=pathlib.Path(sys.argv[1]);r=json.loads((p/'proof.json').read_text())
sha=lambda x:hashlib.sha256(x.read_bytes()).hexdigest()
assert r['actual_native'] and r['fixture_not_world'] and not r['photo_acceptance'] and r['same_owner_no_extra_geometry'] and r['collision_disabled'] and r['tessellation_not_tested'] and r['shader_unmodified']
assert r['native_source_effective_earth_width_m']==4.6 and r['corrected_effective_earth_width_m']==2.3
a=r['assets'];assert len(a)==4 and a[1]['albedo_instance']==a[3]['albedo_instance'] and a[1]['normal_instance']==a[3]['normal_instance']
assert sha(p/'native-active-shader.gdshader')==r['shader_sha256'] and (p/'native-active-shader.gdshader').stat().st_size>1000
assert len(r['native_uv_scales'])==4 and all(abs(u-x['uv_scale'])<1e-6 for u,x in zip(r['native_uv_scales'],a))
assert abs(a[3]['uv_scale']/a[1]['uv_scale']-2)<1e-6 and all(x['displacement_scale']==0 and x['detiling_rotation']==0 and x['detiling_shift']==0 for x in a)
m=r['mapping'];orig=np.fromfile(p/'control-original.rf',dtype='<u4').reshape(256,256);uv=np.fromfile(p/'control-uv.rf',dtype='<u4').reshape(256,256)
assert sha(p/'control-original.rf')==m['source_sha256'] and sha(p/'control-uv.rf')==m['candidate_sha256'] and sha(p/'height.rf')==m['height_sha256']
changed=orig!=uv;w=(uv>>14)&255
assert changed.sum()==m['changed'] and (changed&(w==255)).sum()==m['core'] and (changed&(w>0)&(w<255)).sum()==m['feather']
assert m['changed']==250 and m['core']==116 and m['feather']==134 and m['source_sha256']=='4137cf71e324bb6f71b1d1f1007ef402b9df97061c97432e61b9c8a386dc8f09' and m['candidate_sha256']=='c1d92bcbe9c3b3f3ec435f91e77256a9fa214f14930735dd562712b2a0e41ffa'
# All changed original words are pure earth base1/overlay0/blend0/no hole.
assert np.all(orig[changed]==1<<27) and np.all(((uv[changed]>>22)&31)==3) and np.all((uv[changed]&~((31<<22)|(255<<14)))==orig[changed])
yy,xx=np.meshgrid(-128+np.arange(256)*.5,-128+np.arange(256)*.5,indexing='ij')
d=np.hypot(xx+81,yy+74.25);v=np.clip((d-3)/1.5,0,1);expected=np.floor(255*(1-(v*v*(3-2*v)))+.5).astype(np.uint32)
expected=np.where(orig==1<<27,expected,0);assert np.array_equal(changed,expected>0) and np.array_equal(w[changed],expected[changed])
for i,row in enumerate(r['states']):
 assert row['ok'] and row['bad']==0 and row['max_height_error_m']<1e-6 and row['native_control_sha256']==row['expected_sha256']==(m['candidate_sha256'] if i==1 else m['source_sha256'])
 assert row['overlay3_points']==(m['changed'] if i==1 else 0) and row['shader_sha256']==r['shader_sha256'] and row['collision_disabled'] and row['tessellation_level']==0
rows={x['tag']:x for x in r['shots']};assert set(rows)=={'original-top','original-2m','original-6m','native-uv-top','native-uv-2m','native-uv-6m','restored-top'}
images={};hashes={}
for k,row in rows.items():
 f=p/(k+'.png');im=Image.open(f).convert('RGB');assert im.size==(1280,700) and row['raster']==[1280,700] and row['shader_sha256']==r['shader_sha256'];images[k]=np.asarray(im,dtype=np.float32);hashes[k]=sha(f)
for view in ('top','2m','6m'):assert rows['original-'+view]['camera']==rows['native-uv-'+view]['camera'] and rows['original-'+view]['projection']==rows['native-uv-'+view]['projection']
assert rows['original-top']['camera']==rows['restored-top']['camera']
top=rows['original-top'];y,x=np.meshgrid(np.arange(700)+.5,np.arange(1280)+.5,indexing='ij')
def roi(poly):
 points=np.array(poly);inside=np.zeros(x.shape,bool)
 for i in range(4):
  u,v=points[i],points[(i+1)%4];inside^=((u[1]>y)!=(v[1]>y))&(x<(v[0]-u[0])*(y-u[1])/(v[1]-u[1]+1e-30)+u[0])
 return inside
def stats(a,b,q):
 diff=np.abs(a-b)[q];assert diff.shape[0]>=100;return {'pixels':int(q.sum()),'mae_rgb':float(diff.mean()),'gt8_fraction':float((diff.max(1)>8).mean())}
before=images['original-top'];after=images['native-uv-top'];protected={}
for k in ['grass','road','unchanged_earth']:
 protected[k]=stats(before,after,roi(top[k]))
protected['outside_conservative_fade']=stats(before,after,~roi(top['fade_extent']))
restored=stats(before,images['restored-top'],np.ones(x.shape,bool))
core=stats(before,after,roi(top['core']))
# The real world scale is independently measured from projected native top view
# core_wide_x interval (5.4 m). Compare repeating scan periods with fractional pixel shifts.
poly=np.array(top['core_wide_x']);xlo=int(np.ceil(poly[:,0].min()));xhi=int(np.floor(poly[:,0].max()));ylo=int(np.ceil(poly[:,1].min()));yhi=int(np.floor(poly[:,1].max()))
ppm=(poly[:,0].max()-poly[:,0].min())/5.4
assert abs(ppm-700/16)<.1 and xhi-xlo>220 and yhi-ylo>40
def period_error(im,metres):
 q=im[ylo:yhi,xlo:xhi,:];shift=ppm*metres;i=int(shift);f=shift-i;n=q.shape[1]-i-1
 z=q[:,i:i+n,:]*(1-f)+q[:,i+1:i+1+n,:]*f
 return float(np.abs(q[:,:n,:]-z).mean())
repeat={'original_2p3m':period_error(before,2.3),'original_4p6m':period_error(before,4.6),'corrected_2p3m':period_error(after,2.3)}
proof={'fixture_only':True,'visual_review_required':True,'photo_acceptance':False,'physical_uv_pixels_per_m':ppm,'repeat_mae':repeat,'pure_earth_core':core,'protected':protected,'restored':restored,'images_sha256':hashes}
(p/'actual-pixel-proof.json').write_text(json.dumps(proof,indent=2)+'\n')
for name,row in protected.items():assert row['mae_rgb']<=1.0 and row['gt8_fraction']<=.005,('protected changed',name,row)
assert restored['mae_rgb']<=1 and restored['gt8_fraction']<=.005
assert core['gt8_fraction']>=.1,'actual visible soil UV effect too weak'
assert repeat['original_4p6m']<=repeat['original_2p3m']*.75,('original physical UV period not demonstrated',repeat)
assert repeat['corrected_2p3m']<=repeat['original_2p3m']*.75 and repeat['corrected_2p3m']<8,('corrected physical scan period not demonstrated',repeat)
print('A139_R9_ACTUAL_PHYSICAL_UV_REVIEW_REQUIRED',proof)
