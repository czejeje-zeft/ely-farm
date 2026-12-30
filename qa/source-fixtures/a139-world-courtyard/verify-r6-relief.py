"""Independent actual R6 diagnostic gate; run only after untouched R5 verify-phase2."""
import hashlib,json,pathlib,sys
import numpy as np
from PIL import Image
p=pathlib.Path(sys.argv[1]);fixture=pathlib.Path(__file__).parent
read=lambda n:json.loads((p/n).read_text());sha=lambda f:hashlib.sha256(f.read_bytes()).hexdigest()
r=read('r6-proof.json');source=read('world-source-receipt.json');prior=read('proof.json');contact=read('r6-contact-source.json');b=read('binding.json');a=json.loads((fixture/'r6-r5-acceptance.json').read_text())
assert r['source_commit']==a['source_commit']=='dea5554de972cdc05bea5f297d20c6febb5949ff' and r['source_receipt_sha256']==sha(p/'world-source-receipt.json')==a['source_receipt_sha256']
assert all(r[k] is True for k in ('actual_world','same_camera_pair_rasters','source_geometry_and_collision_restored','a55_and_a57_preserved','source_grass_buffers_restored','night_not_tested_by_r6')) and not r['visual_acceptance']
assert prior['candidate']['height_sha256']==a['height_sha256'] and prior['candidate']['control_sha256']==a['control_sha256'] and prior['geometry_preserved'] and prior['physical_preserved']
assert abs(contact['zero_vertex_padding_m']-np.sqrt(2)*.25)<1e-6 and contact['zero_boundary_band_m']==.25
assert r['contact_receipt_sha256']==sha(p/'r6-contact-source.json') and contact['lawn_sites_exact']==1677 and contact['dynamic_tree_root_count']==8 and contact['eligible_stream_count']==len(contact['eligible_stream_cells'])>0 and contact['stone_contact_count']>0
c=r['candidate'];m=c['metrics'];assert c['ok'] and c['candidate_not_equivalent'] and c['native_regions']==6 and c['vertex_spacing_m']==.25 and c['collision_disabled'] and c['exact_coarse_R5_control_color'] and c['texture_count']==3
assert c['native_mask_mismatch']==c['native_control_id_mismatch']==c['native_zero_constraint_mismatch']==0 and c['native_height_error_m']<=1e-6 and c['max_zero_contact_deviation_m']<=1e-6
assert m['visible']==16354 and m['exterior']==14878 and m['underlap']==1476 and m['core']==14399 and m['outside']==67551 and m['road']==525 and m['old_control_mismatch']==m['old_color_mismatch']==0
assert m['nonzero']>=100 and m['positive']>0 and m['negative']>0 and m['max_abs_displacement']<=.0100001 and m['contact_zero']>0 and c['raw_maps_unchanged']==b['outputs']
for row in c['source_scan_receipts']:
 q=source['roles'][row['role']];assert row['raw_sha256']==q['raw_sha256'] and row['path']==q['path']
for n,ext in [('height','.rf'),('control','.rf'),('color','.rgba')]:
 f=p/('r6-'+n+ext);assert f.stat().st_size==256*384*4 and sha(f)==c[n+'_sha256']
h=np.fromfile(p/'r6-height.rf',dtype='<f4').reshape(384,256);control=np.fromfile(p/'r6-control.rf',dtype='<u4').reshape(384,256)
x,z=np.meshgrid(-96+np.arange(256)*.25,-128+np.arange(384)*.25)
rect=lambda a,b,w,d:(x>=a)&(x<=a+w)&(z>=b)&(z<=b+d)
in_tile=rect(-92,-109,38,50);protect=rect(-88,-107,31,31.5);core=(x>-87.5)&(x<-57.5)&(z>-106.5)&(z<-76);exterior=in_tile&~protect;underlap=in_tile&protect&~core;road=rect(-195,-5,390,6)|rect(-65,-65,5,60)|rect(140,-70,6,65)
visible=(control&4)==0;assert np.array_equal(visible,in_tile&~core) and np.all(((control>>27)&31)[exterior&road]==2) and np.all(((control>>27)&31)[exterior&~road]==1)
assert np.max(np.abs(h[exterior]-.04))<=.0100001 and np.max(np.abs(h[exterior&road]-.04))<=1e-6
edge=np.minimum.reduce([x+88,-57-x,z+107,-75.5-z]);assert np.max(np.abs(h[underlap]-(.04-.002*np.clip(edge[underlap]/.5,0,1))))<=1e-6 and np.max(h[underlap])<source['protected_a57_visual_owner']['visual_floor_min_y']
# Independent actual source stream root disks and all recorded tree/stone/garden contacts.
zero=np.zeros(h.shape,dtype=bool)
for i,j in contact['eligible_stream_cells']:
 cx=(i+.5)*.5;cz=(j+.5)*.5;zero|=(x-cx)**2+(z-cz)**2<=(.355+np.sqrt(2)*.25)**2
for d in contact['contact_disks']:
 cx,cz=d['xz'];zero|=(x-cx)**2+(z-cz)**2<=(d['radius_m']+np.sqrt(2)*.25)**2
outer=np.minimum.reduce([x+92,-54-x,z+109,-59-z])<=.25
def distrect(a,b,w,d):return np.hypot(np.maximum(np.maximum(a-x,x-a-w),0),np.maximum(np.maximum(b-z,z-b-d),0))
edge_band=outer|(distrect(-88,-107,31,31.5)<=.25)|(distrect(-195,-5,390,6)<=.25)|(distrect(-65,-65,5,60)<=.25)|(distrect(140,-70,6,65)<=.25)
assert np.max(np.abs(h[exterior&(zero|edge_band)]-.04),initial=0)<=1e-6
# Matched actual native viewport captures. Geometry height proof—not pixel delta alone—establishes true relief.
shots=r['captures'];assert len(shots)==6
images={};pairs={}
for i,d in enumerate((0,2,8)):
 base,alt=shots[2*i:2*i+2];assert base['distance_m']==alt['distance_m']==d and not base['relief'] and alt['relief']
 assert base['shot']['camera']==alt['shot']['camera'] and base['shot']['clock']==alt['shot']['clock'] and abs(alt['native_target_y']-base['native_target_y'])>=.003-1e-6
 for row in (base,alt):
  s=row['shot'];f=p/(s['tag']+'.png');assert s['frames_observed']>=4 and s['msaa_3d']==0 and s['size']==[1280,700] and Image.open(f).size==(1280,700);images[s['tag']]={'sha256':sha(f),'bytes':f.stat().st_size}
 im=lambda r:np.asarray(Image.open(p/(r['shot']['tag']+'.png')).convert('RGB'),dtype=np.int16)
 delta=np.abs(im(base)-im(alt));pairs[str(d)]={'mean_absolute_pixel_delta':float(delta.mean()),'pixels_delta_gt8':int((delta.max(axis=2)>8).sum()),'native_target_delta_m':float(alt['native_target_y']-base['native_target_y'])}
# Prior R5 SW seam mask remains a strict guard under finer terrain grid, not arbitrary color.
mask0=json.loads((fixture/'prior-r4-daylight-gap-mask.json').read_text());old=np.zeros((700,1280),bool)
for yy,x0,x1 in mask0['rle_row_x0_x1_exclusive']:old[yy,x0:x1]=True
assert int(old.sum())==11136 and hashlib.sha256(old.astype(np.uint8).tobytes()).hexdigest()==mask0['prior_mask_sha256'] and shots[0]['shot']['camera']==mask0['prior_camera']
marker=np.asarray(Image.open(p/'source-owner-magenta.png').convert('RGB'),dtype=np.int16);roi=(marker[:,:,0]>150)&(marker[:,:,2]>150)&(marker[:,:,1]<80)&(marker[:,:,0]-marker[:,:,1]>70)&(marker[:,:,2]-marker[:,:,1]>70)
rgb=np.array([101,131,141]);alt=np.asarray(Image.open(p/'r6-0m-relief.png').convert('RGB'),dtype=np.int16);pad=np.pad(alt,((1,1),(1,1),(0,0)),mode='edge');lo=alt.copy();hi=alt.copy()
for dy in range(3):
 for dx in range(3):q=pad[dy:dy+700,dx:dx+1280];np.minimum(lo,q,out=lo);np.maximum(hi,q,out=hi)
flat=old&(np.max(hi-lo,axis=2)<=2);cells=set(map(tuple,np.argwhere(flat)));largest=0
while cells:
 work=[cells.pop()];count=0
 while work:
  yy,xx=work.pop();count+=1
  for q in ((yy-1,xx),(yy+1,xx),(yy,xx-1),(yy,xx+1)):
   if q in cells:cells.remove(q);work.append(q)
 largest=max(largest,count)
seam={'exact_roi':int(np.all(alt==rgb,axis=2)[roi].sum()),'near_roi':int(np.all(abs(alt-rgb)<=2,axis=2)[roi].sum()),'gray96_roi':int(np.all(alt==96,axis=2)[roi].sum()),'flat_count':int(flat.sum()),'largest4connected':largest}
report={'actual_world':True,'native_relief_proven':True,'visual_review_required':True,'photoreal_acceptance':False,'seam':seam,'pairs':pairs,'actual_images':images}
(p/'r6-actual-verification.json').write_text(json.dumps(report,indent=2)+'\n')
assert seam['exact_roi']<=100 and seam['near_roi']<=200 and seam['gray96_roi']<=100 and seam['flat_count']<=200 and seam['largest4connected']<=100,'R6 newer geometry regressed reviewed R5 SW seam'
print('A139_R6_NATIVE_FINE_GEOMETRY_AND_SAME_CAMERA_DAY_REVIEW_REQUIRED')
