"""Independent R10 real natural-component UV raster proof, actual world only."""
import hashlib,json,sys,pathlib,re
import numpy as np
from PIL import Image
p=pathlib.Path(sys.argv[1]);fixture=pathlib.Path(__file__).parent
read=lambda n:json.loads((p/n).read_text())
sha=lambda f:hashlib.sha256(f.read_bytes()).hexdigest()
r=read('r10-proof.json');old=read('proof.json');a=json.loads((fixture/'r10-acceptance.json').read_text())
assert r['actual_world'] and r['source_restoration_exact'] and not r['source_restoration_pending'] and not r['visual_acceptance'] and r['native_same_owner_no_geometry_no_tessellation']
assert all(r['restoration_flags'].values()) and r['restoration_flags']==read('r10-restoration.json')
assert r['source_receipt_sha256']==a['source_receipt_sha256']==sha(p/'world-source-receipt.json') and r['contact_receipt_sha256']==a['contact_receipt_sha256']==sha(p/'r10-contact-source.json')
assert old['physical_preserved'] and old['geometry_preserved'] and old['a55_preserved'] and old['candidate']['height_sha256']==a['height_sha256'] and old['candidate']['control_sha256']==a['control_sha256']
setup=r['setup'];m=setup['mapping'];original=setup['original'];assert setup['ok'] and m['ok'] and m['not_circular_mask'] and m['natural_component_vertices']==28 and m['full_cells']==17 and m['weights']=={'128':15,'180':5,'255':8} and m['min_protected_clearance_m']>.8
assert m['source_sha256']==a['control_sha256']==sha(p/'r10-control-source.rf') and m['candidate_sha256']==a['candidate_control_sha256']==sha(p/'r10-control-candidate.rf')
src=np.fromfile(p/'r10-control-source.rf',dtype='<u4').reshape(256,256);dst=np.fromfile(p/'r10-control-candidate.rf',dtype='<u4').reshape(256,256);changed=src!=dst
assert changed.sum()==28 and np.all(src[changed]==1<<27) and np.all(((dst[changed]>>22)&31)==3) and np.all((dst[changed]&np.uint32(0xffffffff^((31<<22)|(255<<14))))==src[changed])
weights=np.where(changed,((dst>>14)&255)/255.,0.);yy,xx=np.where(changed)
# Independent exact connected component BFS from actual seed, no synthetic circle.
seed=(115,110) # overwritten by explicit world-to-grid below
seed=(round((-70.5+128)*2),round((-73+128)*2));stack=[seed];component={seed}
while stack:
 y,x=stack.pop()
 for q in [(y-1,x),(y+1,x),(y,x-1),(y,x+1)]:
  if 0<=q[0]<256 and 0<=q[1]<256 and q not in component and src[q]==1<<27:component.add(q);stack.append(q)
assert component==set(zip(yy.tolist(),xx.tolist()))
for y,x in component:
 d=min(np.hypot(dx,dy)*.5 for dx in range(-3,4) for dy in range(-3,4) if (y+dy,x+dx) not in component)
 assert ((dst[y,x]>>14)&255)==int(np.floor(min(d,1.)*255+.5))
assert original['assets'][1]['albedo_id']==setup['alternate_asset']['albedo_id'] and original['assets'][1]['normal_id']==setup['alternate_asset']['normal_id'] and abs(setup['alternate_asset']['uv_scale']/original['assets'][1]['uv_scale']-2)<1e-6
assert original['grid']['ok'] and original['grid']['native_control_sha256']==a['control_sha256']
def native_state(s,i):
 assert s['ok'] and s['variant']==i and s['body_exact'] and s['assets_exact'] and s['collision_disabled'] and s['tessellation_level']==0 and s['no_shader_override']
 g=s['grid'];assert g['ok'] and g['bad']==0 and g['visible']==4237 and g['color_exact'] and g['native_color_sha256']==original['grid']['native_color_sha256'] and g['max_height_error_m']<1e-6
 assert g['native_control_sha256']==g['expected_control_sha256']==(a['candidate_control_sha256'] if i==2 else a['control_sha256'])
 assert s['texture_count']==(3 if i==0 else 4) and s['active_shader_sha256']==original['shader_sha256']
 assert len(s['native_uv_scales'])==s['texture_count'] and all(abs(z-v['uv_scale'])<1e-6 for z,v in zip(s['native_uv_scales'],original['assets']))
 if i:assert abs(s['native_uv_scales'][3]/s['native_uv_scales'][1]-2)<1e-6
def image(tag):
 im=Image.open(p/(tag+'.png')).convert('RGB');assert im.size==(1280,700);return np.asarray(im,dtype=np.int16)
def marker(im):return (im[:,:,0]>150)&(im[:,:,2]>150)&(im[:,:,1]<80)&(im[:,:,0]-im[:,:,1]>70)&(im[:,:,2]-im[:,:,1]>70)
def poly_mask(poly):
 a=np.asarray(poly,float);y,x=np.meshgrid(np.arange(700)+.5,np.arange(1280)+.5,indexing='ij');inside=np.zeros(x.shape,bool)
 for i in range(4):
  q,v=a[i],a[(i+1)%4];inside^=((q[1]>y)!=(v[1]>y))&(x<(v[0]-q[0])*(y-q[1])/(v[1]-q[1]+1e-30)+q[0])
 return inside
def erode(mask,d=3):
 pad=np.pad(mask,d,constant_values=False);out=np.ones_like(mask)
 for dy in range(2*d+1):
  for dx in range(2*d+1):out&=pad[dy:dy+mask.shape[0],dx:dx+mask.shape[1]]
 return out
def dilate(mask,d=3):
 pad=np.pad(mask,d,constant_values=False);out=np.zeros_like(mask)
 for dy in range(2*d+1):
  for dx in range(2*d+1):out|=pad[dy:dy+mask.shape[0],dx:dx+mask.shape[1]]
 return out
def stats(a,b,mask):
 if mask.sum()<100:return {'pixels':int(mask.sum()),'insufficient':True}
 d=np.abs(a-b)[mask];return {'pixels':int(mask.sum()),'mae_rgb':float(d.mean()),'gt8_fraction':float((d.max(1)>8).mean())}
def project_surface(camera,owner,aspect):
 v=list(map(float,re.findall(r'-?\d+(?:\.\d+)?',camera)));X,Y,Z,O=map(np.array,[v[:3],v[3:6],v[6:9],v[9:12]])
 y,x=np.where(owner);u=((x+.5)/1280*2-1)*aspect*np.tan(np.deg2rad(36));v=(1-(y+.5)/700*2)*np.tan(np.deg2rad(36));direction=u[:,None]*X+v[:,None]*Y-Z
 with np.errstate(divide='ignore',invalid='ignore'):t=(.04-O[1])/direction[:,1];q=O+direction*t[:,None]
 good=(t>0)&np.all(np.isfinite(q),axis=1)
 gx=(q[good,0]+128)*2;gz=(q[good,2]+128)*2;i=np.floor(gx).astype(int);j=np.floor(gz).astype(int);fx=gx-i;fz=gz-j
 def at(x,y):return weights[np.clip(y,0,255),np.clip(x,0,255)]
 w=(at(i,j)*(1-fx)+at(i+1,j)*fx)*(1-fz)+(at(i,j+1)*(1-fx)+at(i+1,j+1)*fx)*fz
 # One metre source-world halo around changed native vertices conservatively covers
 # .5m control interpolation diagonals, with three more raster pixels for silhouette.
 close=np.zeros(len(gx),bool)
 for yi,xi in component:close|=(np.hypot(gx-xi,gz-yi)<=2.0)
 active=np.zeros(owner.shape,float);support=np.zeros(owner.shape,bool);active[y[good],x[good]]=w;support[y[good],x[good]]=close
 return active,support
rows={};assert [v['distance_m'] for v in r['views']]==[2,6]
for v in r['views']:
 d=int(v['distance_m']);s=v['source_owner'];proj=s['projection'];assert s['ok'] and s['owner_fraction']>=.8 and s['projected_pixels']>=(10000 if d==2 else 1000)
 assert proj['ok'] and proj['raster']==proj['window_size']==[1280,700] and proj['clip_vs_native_final_max_error_px']<=.05
 assert np.max(np.linalg.norm(np.asarray(s['target_polygon'])-np.asarray(proj['native_final_polygon']),axis=1))<=.05
 owner=marker(image(s['shot']['tag']));poly=poly_mask(s['target_polygon']);assert int(poly.sum())>=(10000 if d==2 else 1000) and (owner&poly).sum()/poly.sum()>=.8
 states=v['states'];assert [q['variant'] for q in states]==[0,1,2]
 assert len({q['shot']['camera'] for q in states+[{'shot':s['shot']}]})==1 and len({q['shot']['clock'] for q in states+[{'shot':s['shot']}]})==1
 for i,q in enumerate(states):native_state(q['state'],i)
 base,unused,uv=[image(q['shot']['tag']) for q in states]
 active,support=project_surface(s['shot']['camera'],owner,proj['logical'][0]/proj['logical'][1]);protected=erode(owner)&~dilate(support)
 core=erode(owner)&(active>=.75)
 rows[str(d)]={'unused_id3_owner':stats(base,unused,erode(owner)),'protected_owner':stats(unused,uv,protected),'actual_core':stats(unused,uv,core),'core_pixels':int(core.sum()),'protected_pixels':int(protected.sum())}
native_state(r['wide_unused'],1);native_state(r['wide_state'],2)
wide=image(r['wide']['tag']);wide_base=image('alternate-probe-on');wide_owner=marker(image('source-owner-magenta'))
_,wide_support=project_surface(r['wide']['camera'],wide_owner,r['views'][0]['source_owner']['projection']['logical'][0]/r['views'][0]['source_owner']['projection']['logical'][1])
wide_protected=stats(wide_base,wide,erode(wide_owner)&~dilate(wide_support))
hist=json.loads((fixture/'prior-r4-daylight-gap-mask.json').read_text());assert r['wide']['camera']==hist['prior_camera'];hm=np.zeros((700,1280),bool)
for y,x0,x1 in hist['rle_row_x0_x1_exclusive']:hm[y,x0:x1]=True
assert int(hm.sum())==11136 and hashlib.sha256(hm.astype(np.uint8).tobytes()).hexdigest()==hist['prior_mask_sha256']
rgb=np.array([101,131,141]);pad=np.pad(wide,((1,1),(1,1),(0,0)),mode='edge');lo=wide.copy();hi=wide.copy()
for dy in range(3):
 for dx in range(3):
  q=pad[dy:dy+700,dx:dx+1280];np.minimum(lo,q,out=lo);np.maximum(hi,q,out=hi)
flat=hm&(np.max(hi-lo,2)<=2);cells=set(map(tuple,np.argwhere(flat)));largest=0
while cells:
 todo=[cells.pop()];count=0
 while todo:
  y,x=todo.pop();count+=1
  for q in [(y-1,x),(y+1,x),(y,x-1),(y,x+1)]:
   if q in cells:cells.remove(q);todo.append(q)
 largest=max(largest,count)
seam={'exact':int(np.all(wide==rgb,2)[wide_owner].sum()),'near':int(np.all(abs(wide-rgb)<=2,2)[wide_owner].sum()),'gray':int(np.all(wide==96,2)[wide_owner].sum()),'flat':int(flat.sum()),'largest':largest}
report={'actual_world':True,'physical_uv_source_fixture_only_prior':True,'no_photo_acceptance':True,'views':rows,'wide_protected':wide_protected,'seam':seam}
(p/'r10-actual-verification.json').write_text(json.dumps(report,indent=2)+'\n')
for d,row in rows.items():
 for k in ['unused_id3_owner','protected_owner']:
  q=row[k];assert not q.get('insufficient',False) and q['mae_rgb']<=1 and q['gt8_fraction']<=.005,('protected native owner drift',d,k,q)
assert not wide_protected.get('insufficient',False) and wide_protected['mae_rgb']<=1 and wide_protected['gt8_fraction']<=.005
assert rows['2']['core_pixels']>=1000 and rows['6']['core_pixels']>=100 and rows['2']['actual_core']['gt8_fraction']>=.02,'actual core effect too weak/occluded'
assert seam['exact']<=100 and seam['near']<=200 and seam['gray']<=100 and seam['flat']<=200 and seam['largest']<=100
print('A139_R10_ACTUAL_NATURAL_PURE_EARTH_UV_REVIEW_REQUIRED',report)
