"""Independent actual same-owner soil UV/tessellation/relief proof. R5 inherited gate runs first."""
import hashlib,json,pathlib,sys,re
import numpy as np
from PIL import Image
p=pathlib.Path(sys.argv[1]);fixture=pathlib.Path(__file__).parent
read=lambda n:json.loads((p/n).read_text());sha=lambda f:hashlib.sha256(f.read_bytes()).hexdigest()
r=read('r8-proof.json');a=json.loads((fixture/'r8-acceptance.json').read_text());old=read('proof.json');restore=read('r8-restoration.json');s=r['setup']
assert r['actual_world'] and r['source_restoration_exact'] and not r['source_restoration_pending'] and not r['visual_acceptance'] and r['native_gpu_visual_only_displacement'] and r['not_android_performance'] and all(restore.values()) and r['restoration_flags']==restore
assert r['source_receipt_sha256']==a['source_receipt_sha256']==sha(p/'world-source-receipt.json') and r['contact_receipt_sha256']==a['contact_receipt_sha256']==sha(p/'r8-contact-source.json')
assert old['candidate']['height_sha256']==a['height_sha256'] and old['candidate']['control_sha256']==a['control_sha256'] and old['physical_preserved'] and old['geometry_preserved'] and old['a55_preserved']
assert s['ok'] and s['mask_sha256']==a['mask_sha256']==sha(p/'r8-soil-mask.l8') and s['earth_intended_physical_width_m']==2.3 and s['original_earth_effective_width_m']==4.6 and s['grass_road_uv_unchanged']
m=s['mask_metrics'];assert m['forbidden_nonzero']==0 and m['nonzero_texels']==572 and m['over10pct_texels']==456 and m['over50pct_texels']==146 and m['contact_padding_m']==.8 and m['soil_control_grass_cutoff']==.15
assert sha(p/'r8-control-source.rf')==a['control_sha256']
control=np.fromfile(p/'r8-control-source.rf',dtype='<u4').reshape(256,256)
mask_arr=np.fromfile(p/'r8-soil-mask.l8',np.uint8).reshape(64,192)/255.
# Exact native generated shader code evidence, pre-insertion alpha/weight formulas intact.
receipts=r['shader_receipts'];assert receipts and all(q['ok'] and q['original_shader_exact_reversible'] and q['extra_sampler_count']==1 for q in receipts)
for base,patched in [('base0','patched0'),('base1','patched1'),('base-buffer','patched-buffer')]:
 x=p/('r8-generated-'+base+'.gdshader');y=p/('r8-generated-'+patched+'.gdshader');assert x.is_file() and y.is_file()
 assert any(q['base_sha256']==sha(x) and q['patched_sha256']==sha(y) for q in receipts)
 old_code=x.read_text();new_code=y.read_text()
 for line in [l for l in old_code.splitlines() if 'float id_weight =' in l or 'world_normal = FAST_WORLD_NORMAL' in l or 'mat.total_weight +=' in l]:assert new_code.count(line)==old_code.count(line)
 if 'buffer' not in base:assert new_code.count('alb.rgb = mix(alb.rgb, r8_alb.rgb')==2 and 'alb.a = ' not in '\n'.join(l for l in new_code.splitlines() if 'r8_' in l)
 else:assert new_code.count('h = mix(h, textureLod')==2
images={}
def image(s):
 f=p/(s['tag']+'.png');assert s['size']==[1280,700] and s['frames_observed']>=4 and s['msaa_3d']==0 and Image.open(f).size==(1280,700);images[s['tag']]={'sha256':sha(f),'bytes':f.stat().st_size};return np.asarray(Image.open(f).convert('RGB'),dtype=np.int16)
def marker(a):return (a[:,:,0]>150)&(a[:,:,2]>150)&(a[:,:,1]<80)&(a[:,:,0]-a[:,:,1]>70)&(a[:,:,2]-a[:,:,1]>70)
def poly_mask(poly):
 a=np.asarray(poly,float);yy,xx=np.meshgrid(np.arange(700)+.5,np.arange(1280)+.5,indexing='ij');inside=np.zeros(xx.shape,bool)
 for i in range(4):
  q=a[i];r=a[(i+1)%4];inside^=((q[1]>yy)!=(r[1]>yy))&(xx<(r[0]-q[0])*(yy-q[1])/(r[1]-q[1]+1e-30)+q[0])
 return inside
def world_mask(camera,owner,proj):
 vals=list(map(float,re.findall(r'-?\d+(?:\.\d+)?',camera)));X,Y,Z,O=map(np.array,[vals[:3],vals[3:6],vals[6:9],vals[9:12]])
 yy,xx=np.where(owner);u=((xx+.5)/1280*2-1)*(proj["logical"][0]/proj["logical"][1])*np.tan(np.deg2rad(36));v=(1-(yy+.5)/700*2)*np.tan(np.deg2rad(36));d=u[:,None]*X+v[:,None]*Y-Z
 with np.errstate(divide='ignore',invalid='ignore'): t=(.04-O[1])/d[:,1];q=O+d*t[:,None]
 good=(t>0)&(q[:,0]>=-88)&(q[:,0]<-76)&(q[:,2]>=-76)&(q[:,2]<-72)
 gx=(q[good,0]+88)/.0625-.5;gz=(q[good,2]+76)/.0625-.5;i=np.floor(gx).astype(int);j=np.floor(gz).astype(int);fx=gx-i;fz=gz-j
 def at(x,y):return mask_arr[np.clip(y,0,63),np.clip(x,0,191)]
 val=(at(i,j)*(1-fx)+at(i+1,j)*fx)*(1-fz)+(at(i,j+1)*(1-fx)+at(i+1,j+1)*fx)*fz
 result=np.zeros(owner.shape,float);result[yy[good],xx[good]]=val
 # Native packed soil blend: only base earth ID1, no hole; grass >=15% is out of scope.
 # Compute independently across all owner pixels, including locations outside local mask.
 gx=(q[:,0]+128)/.5;gz=(q[:,2]+128)/.5
 with np.errstate(invalid='ignore'):
  i=np.floor(gx).astype(int);j=np.floor(gz).astype(int)
 fx=gx-i;fz=gz-j
 def grass_at(x,y):
  c=control[np.clip(y,0,255),np.clip(x,0,255)]
  return np.where(((c>>27)&31)==1,np.where((c&4)==0,((c>>14)&255)/255.,1.),1.)
 grass=(grass_at(i,j)*(1-fx)+grass_at(i+1,j)*fx)*(1-fz)+(grass_at(i,j+1)*(1-fx)+grass_at(i+1,j+1)*fx)*fz
 grass_mask=np.zeros(owner.shape,bool);grass_mask[yy,xx]=(grass>=.15)&(t>0)
 # A bilinear mask texel may span the precise .15 threshold. A .25 control
 # witness exceeds worst-case bilinear control variation over its .0625m footprint
 # (~.09 normalized blend), and is surrounded by the additional raster ring.
 grass_core=np.zeros(owner.shape,bool);grass_core[yy,xx]=(grass>=.25)&(t>0)
 return result,grass_mask,grass_core

def dilate(mask,r=3):
 # Three raster pixels account for marker silhouette and sampling edge. At the
 # support boundary the 2cm maximum is tapered to zero, not a full 2cm jump;
 # no debug signal allowance outside this conservative raster band.
 pad=np.pad(mask,r,constant_values=False);out=np.zeros_like(mask)
 for dy in range(2*r+1):
  for dx in range(2*r+1):out|=pad[dy:dy+mask.shape[0],dx:dx+mask.shape[1]]
 return out
def erode(mask,r=3):
 pad=np.pad(mask,r,constant_values=False);out=np.ones_like(mask)
 for dy in range(2*r+1):
  for dx in range(2*r+1):out&=pad[dy:dy+mask.shape[0],dx:dx+mask.shape[1]]
 return out
def metrics(a,b,roi):
 d=np.abs(a-b)[roi];m=d.max(1);return {'pixels':int(roi.sum()),'mae_rgb':float(d.mean()),'gt8_fraction':float((m>8).mean()),'gt16_fraction':float((m>16).mean())}
rows={};assert [v['distance_m'] for v in r['views']]==[2,6]
for v in r['views']:
 distance=int(v['distance_m']);s0=v['source_owner'];proj=s0['projection'];assert s0['ok'] and s0['owner_fraction']>=.8 and s0['projected_pixels']>=(10000 if distance==2 else 1000)
 assert proj['ok'] and proj['raster']==proj['window_size']==[1280,700] and proj['nominal']==[1280,720] and proj['content_scale_mode']==1 and proj['content_scale_aspect']==4
 logical=np.asarray(proj['logical'],float);raster=np.asarray(proj['raster'],float);scale=np.asarray(proj['native_final_scale'],float)
 assert np.max(abs(scale-raster/logical))<1e-5 and np.max(abs(scale*logical-raster))<.05
 assert proj['clip_vs_native_final_max_error_px']<=.05 and np.max(np.linalg.norm(np.asarray(s0['target_polygon'])-np.asarray(proj['native_final_polygon']),axis=1))<=.05
 src=image(s0['shot']);own=marker(src);po=poly_mask(s0['target_polygon']);assert int(po.sum())>=(10000 if distance==2 else 1000) and (own&po).sum()/po.sum()>=.8
 states=v['states'];assert [x['variant'] for x in states]==[0,1,2,3,4] and len({x['shot']['camera'] for x in states+[{'shot':s0['shot']} ]})==1 and len({x['shot']['clock'] for x in states+[{'shot':s0['shot']}]})==1
 for i,q in enumerate(states):
  ss=q['state'];assert ss['ok'] and ss['source_body_exact']
  if i==0:assert ss['assets_exact'] and ss['native_main_code_sha256']==s['original_shader_sha256']
  else:
   assert ss['assets_exact_except_earth_displacement'] and ss['native_main_mask_bound'] and ss['native_buffer_mask_bound'] and ss['native_buffer_uv_correction_bound'] and ss['native_code_exact'] and ss['original_pbr_weight_and_road_grass_uv_preserved'] and ss['collision_disabled']
   assert ss['native_tessellation_level']==(3 if i>=2 else 0) and ss['native_material_tessellation_level']==(3 if i>=2 else 0) and ss['native_subdiv']==(8 if i>=2 else 1) and ss['near_spacing_m']==(.0625 if i>=2 else .5)
   assert ss['native_main_code_sha256']==sha(p/('r8-generated-patched%d.gdshader'%int(i>=2)))
   assert ss['native_buffer_code_sha256']==(sha(p/'r8-generated-patched-buffer.gdshader') if i>=2 else 'none')
   if i>=2:assert q['buffer']['ok'] and q['buffer']['nonzero_encoded_y_pixels']>0 and q['buffer']['valid_buffer_pixels']>100
 base,uv,tess,relief,debug=[image(q['shot']) for q in states];mw,grass_mask,grass_core=world_mask(s0['shot']['camera'],own,proj);active=own&(mw>.08);zero=erode(own)&~dilate(mw>0);protected_grass=zero&erode(grass_mask)
 assert active.sum()>100 and zero.sum()>100
 assert not np.any((mw>0)&erode(grass_core,3)), 'nonzero projected soil mask in protected grass interior'
 # The diagnostic is native interpolated APPLIED displacement varying, blue at zero.
 signal=((debug[:,:,0]>40)&(debug[:,:,0]>debug[:,:,2]*1.6)&(debug[:,:,0]>debug[:,:,1]*1.3))|((debug[:,:,1]>40)&(debug[:,:,1]>debug[:,:,2]*1.6)&(debug[:,:,1]>debug[:,:,0]*1.3))
 sig_inside=int((signal&active).sum());sig_outside=int((signal&zero).sum());assert sig_outside==0,'actual displacement debug signal outside 3px conservative mask boundary';assert sig_inside>30,'no actual native GPU displacement color witness in source-owner mask'
 zero_pairs={'earth_UV_vs_R5':metrics(base,uv,zero),'tess_flat_vs_uv':metrics(uv,tess,zero),'relief_vs_tess_flat':metrics(tess,relief,zero)}
 grass_pairs={name:metrics(x,y,protected_grass) for name,x,y in [('earth_UV_vs_R5',base,uv),('tess_flat_vs_uv',uv,tess),('relief_vs_tess_flat',tess,relief)]} if protected_grass.sum()>=100 else {}
 # Locked static ground in padded zero-mask interior: temporal raster rounding allows
 # only very small differences. No arbitrary tuning on failure.
 for name,vv in {**{'zero_'+k:v for k,v in zero_pairs.items()},**{'grass_'+k:v for k,v in grass_pairs.items()}}.items():
  assert vv['mae_rgb']<=1.0 and vv['gt8_fraction']<=.005,('protected zero-mask raster changed',distance,name,vv)
 rows[str(distance)]={'protected_zero_pairs':zero_pairs,'protected_grass_pairs':grass_pairs,'protected_grass_pixels':int(protected_grass.sum()),'active_owner_pixels':int(active.sum()),'zero_mask_owner_pixels':int(zero.sum()),'earth_UV_vs_R5_active':metrics(base,uv,active),'earth_UV_vs_R5_zero_mask':metrics(base,uv,zero),'tess_flat_vs_uv_active':metrics(uv,tess,active),'same_owner_relief_vs_tess_flat_active':metrics(tess,relief,active),'same_owner_relief_vs_tess_flat_zero_mask':metrics(tess,relief,zero),'native_applied_displacement_color_pixels_inside':sig_inside,'native_applied_displacement_color_pixels_zero_mask':sig_outside,'raw_frame_cost':[{'variant':q['variant'],'frame_ms_p95':q['shot']['frame_ms_p95'],'primitives':q['shot']['primitives'],'draw_calls':q['shot']['draw_calls']} for q in states]}
# Prior actual historical SW seam guard. No separate patch/overlay exists.
wide=image(r['wide']);ws=r['wide_state'];assert ws['ok'] and ws['native_code_exact'] and ws['native_buffer_uv_correction_bound'] and ws['native_main_code_sha256']==sha(p/'r8-generated-patched1.gdshader') and ws['native_buffer_code_sha256']==sha(p/'r8-generated-patched-buffer.gdshader')
# Static blue sky visible in the original R5 SW same-camera proof; source excludes
# terrain/foreground with upper 25% + conservative chromatic mask and a 3px erosion.
wide_base=np.asarray(Image.open(p/'alternate-probe-on.png').convert('RGB'),np.int16)
sky=(wide_base[:,:,2]>wide_base[:,:,0]*1.2)&(wide_base[:,:,2]>wide_base[:,:,1]*1.05)&(wide_base[:,:,2]>90)
sky[175:,:]=False;sky=erode(sky)
sky_metrics=metrics(wide_base,wide,sky) if sky.sum()>=100 else {'pixels':int(sky.sum()),'status':'insufficient visible static sky; no raster claim'}
if sky.sum()>=100:assert sky_metrics['mae_rgb']<=1 and sky_metrics['gt8_fraction']<=.005,('protected sky pixels changed',sky_metrics)
hist=json.loads((fixture/'prior-r4-daylight-gap-mask.json').read_text());assert r['wide']['camera']==hist['prior_camera'];hm=np.zeros((700,1280),bool)
for yy,x0,x1 in hist['rle_row_x0_x1_exclusive']:hm[yy,x0:x1]=True
assert int(hm.sum())==11136 and hashlib.sha256(hm.astype(np.uint8).tobytes()).hexdigest()==hist['prior_mask_sha256']
roi=marker(np.asarray(Image.open(p/'source-owner-magenta.png').convert('RGB'),np.int16));rgb=np.array([101,131,141]);pad=np.pad(wide,((1,1),(1,1),(0,0)),mode='edge');lo=wide.copy();hi=wide.copy()
for dy in range(3):
 for dx in range(3):q=pad[dy:dy+700,dx:dx+1280];np.minimum(lo,q,out=lo);np.maximum(hi,q,out=hi)
flat=hm&(np.max(hi-lo,2)<=2);cells=set(map(tuple,np.argwhere(flat)));largest=0
while cells:
 todo=[cells.pop()];count=0
 while todo:
  yy,xx=todo.pop();count+=1
  for q in [(yy-1,xx),(yy+1,xx),(yy,xx-1),(yy,xx+1)]:
   if q in cells:cells.remove(q);todo.append(q)
 largest=max(largest,count)
seam={'exact':int(np.all(wide==rgb,2)[roi].sum()),'near':int(np.all(abs(wide-rgb)<=2,2)[roi].sum()),'gray':int(np.all(wide==96,2)[roi].sum()),'flat':int(flat.sum()),'largest':largest}
relief_witness=rows['2']['same_owner_relief_vs_tess_flat_active']['gt8_fraction']>=.02
report={'actual_world':True,'native_same_owner_geometry_witness':True,'relative_software_frame_cost_only':True,'close_same_material_relief_witness_at_least_2pct':relief_witness,'visual_independent_review_required':True,'photoreal_acceptance':False,'rows':rows,'protected_sky':sky_metrics,'seam':seam,'images':images}
(p/'r8-actual-verification.json').write_text(json.dumps(report,indent=2)+'\n')
assert seam['exact']<=100 and seam['near']<=200 and seam['gray']<=100 and seam['flat']<=200 and seam['largest']<=100,'native tessellation regressed accepted R5 seam'
assert relief_witness,'actual same-owner close relief pixel witness below 2%; no meaningful relief visible'
print('A139_R8_ACTUAL_OWNER_EARTH_UV_AND_TESSELLATION_REVIEW_REQUIRED')
