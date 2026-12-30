"""Independent actual R7 owner + source parity + pixel witness. R5 inherited gate runs first."""
import hashlib,json,pathlib,sys
import numpy as np
from PIL import Image
p=pathlib.Path(sys.argv[1]);fixture=pathlib.Path(__file__).parent
read=lambda n:json.loads((p/n).read_text());sha=lambda f:hashlib.sha256(f.read_bytes()).hexdigest()
r=read('r7-proof.json');a=json.loads((fixture/'r7-acceptance.json').read_text());source=read('world-source-receipt.json');b=read('binding.json');old=read('proof.json');restore=read('r7-restoration.json')
assert r['actual_world'] and not r['visual_acceptance'] and r['source_restoration_exact'] and not r['source_restoration_pending'] and all(restore.values()) and r['restoration_flags']==restore
assert r['source_receipt_sha256']==a['source_receipt_sha256']==sha(p/'world-source-receipt.json') and r['actual_contact_receipt_sha256']==a['contact_receipt_sha256']==sha(p/'r7-contact-source.json')
assert old['candidate']['height_sha256']==a['height_sha256'] and old['candidate']['control_sha256']==a['control_sha256'] and old['physical_preserved'] and old['geometry_preserved'] and old['a55_preserved']
c=r['geometry'];g=c['geometry'];q=c['native_geometry_parity'];assert c['ok'] and c['collision_objects']==0 and q['ok'] and q['opaque_feather_shared_normals_exact'] and c['actual_material_equivalence_not_claimed'] and c['candidate_not_equivalent']
assert g['center_xz']==[-81.0,-74.25] and g['patch_width_m']==1.1 and g['spacing_m']==.025 and g['vertex_count']==2025 and g['total_triangles']==3872 and g['interior_triangles']==2048 and g['feather_triangles']==1824 and g['vertices_over3mm']==1212 and .0029999<=g['source_clearance_m']<=.0030001 and .01999<=g['max_positive_rise_m']<=.0200001
for name,row in q['surfaces'].items():
 assert row['same_index_uv_color'] and row['xz_mismatches']==0 and row['minimum_relief_y']>=.04299999 and row['max_rise_m']<=.0200001 and row['normal_min_y']>.9
 assert row['flat_vertices_sha256']=='6e148178b89a60495611579fac48babca0dca2f1fc1512fb098fb52e89934289' and row['relief_vertices_sha256']=='08b234ff558aa1eeb21ed46b4a265a7443627edb7acc874b2d51b7cd441f4592' and row['relief_normal_sha256']=='d1c6561e275bf019d809c3ad4c2b51d68eb4c030da2968212d0c0dd7379ccb93'
for n,h in c['source_hashes'].items():
 if n.startswith('a139-world-pilot/'):assert b['outputs'][n]==h
 else:assert any(row.get('path')==n and row.get('raw_sha256')==h for row in source['roles'].values())
images={}
def image(s):
 f=p/(s['tag']+'.png');assert s['size']==[1280,700] and s['frames_observed']>=4 and s['msaa_3d']==0 and Image.open(f).size==(1280,700)
 images[s['tag']]={'sha256':sha(f),'bytes':f.stat().st_size};return np.asarray(Image.open(f).convert('RGB'),dtype=np.int16)
def polygon(poly,scale=1.):
 poly=np.asarray(poly,dtype=float);poly=poly.mean(0)+(poly-poly.mean(0))*scale
 yy,xx=np.meshgrid(np.arange(700)+.5,np.arange(1280)+.5,indexing='ij');inside=np.zeros(xx.shape,bool)
 for i in range(4):
  a=poly[i];b=poly[(i+1)%4];cross=((a[1]>yy)!=(b[1]>yy))&(xx<(b[0]-a[0])*(yy-a[1])/(b[1]-a[1]+1e-30)+a[0]);inside^=cross
 return inside
def marker(img):return (img[:,:,0]>150)&(img[:,:,2]>150)&(img[:,:,1]<80)&(img[:,:,0]-img[:,:,1]>70)&(img[:,:,2]-img[:,:,1]>70)
def measure(a,b,mask):
 d=np.abs(a-b)[mask];m=d.max(1);return {'pixels':int(mask.sum()),'mae_rgb':float(d.mean()),'max_channel_delta_gt8_fraction':float((m>8).mean()),'max_channel_delta_gt16_fraction':float((m>16).mean()),'mean_luma_a':float(np.dot(a[mask],[.2126,.7152,.0722]).mean()),'mean_luma_b':float(np.dot(b[mask],[.2126,.7152,.0722]).mean())}
rows={}
assert [x['distance_m'] for x in r['views']]==[2,6]
for v in r['views']:
 d=int(v['distance_m']);minimum=10000 if d==2 else 1000;s=v['source_owner'];t=v['patch_owner'];assert s['ok'] and t['ok'] and s['owner_fraction']>=.8 and t['owner_fraction']>=.8 and s['projected_pixels']>=minimum and t['projected_pixels']>=minimum
 si=image(s['shot']);ti=image(t['shot']);sm=polygon(s['target_polygon']);tm=polygon(t['target_polygon']);svisible=sm&marker(si);tvisible=tm&marker(ti)
 assert int(sm.sum())>=minimum and int(tm.sum())>=minimum and svisible.sum()/sm.sum()>=.8 and tvisible.sum()/tm.sum()>=.8
 both=svisible&tvisible;assert both.sum()/sm.sum()>=.65
 assert len(v['captures'])==3 and [x['tag'] for x in v['captures']]==[f'r7-{d}m-r5-source',f'r7-{d}m-flat-pbr',f'r7-{d}m-scan-relief']
 assert len({x['camera'] for x in v['captures']+[s['shot'],t['shot']]})==1 and len({x['clock'] for x in v['captures']+[s['shot'],t['shot']]})==1
 base,flat,detail=map(image,v['captures']);core=both&polygon(s['target_polygon'],.7);edge=both&~polygon(s['target_polygon'],.75);assert core.sum()>100 and edge.sum()>100
 # Use the actual marker intersection to exclude foliage, garage slabs and camera background.
 rows[str(d)]={'source_owner_fraction':float(svisible.sum()/sm.sum()),'patch_owner_fraction':float(tvisible.sum()/tm.sum()),'actual_common_owner_pixels':int(both.sum()),'flat_material_vs_R5_core':measure(base,flat,core),'flat_material_vs_R5_edge':measure(base,flat,edge),'same_PBR_relief_vs_flat_core':measure(flat,detail,core),'same_PBR_relief_vs_flat_edge':measure(flat,detail,edge)}
 assert marker(flat)[both].sum()<=max(10,.001*both.sum()) and marker(detail)[both].sum()<=max(10,.001*both.sum()),'magenta diagnostic marker contamination'
# Historical R5 seam guard for actual original SW camera with new patch installed.
wide=image(r['wide']);hist=json.loads((fixture/'prior-r4-daylight-gap-mask.json').read_text());assert r['wide']['camera']==hist['prior_camera'];hm=np.zeros((700,1280),bool)
for y,x0,x1 in hist['rle_row_x0_x1_exclusive']:hm[y,x0:x1]=True
assert int(hm.sum())==11136 and hashlib.sha256(hm.astype(np.uint8).tobytes()).hexdigest()==hist['prior_mask_sha256']
roi=marker(np.asarray(Image.open(p/'source-owner-magenta.png').convert('RGB'),np.int16));rgb=np.array([101,131,141]);pad=np.pad(wide,((1,1),(1,1),(0,0)),mode='edge');lo=wide.copy();hi=wide.copy()
for dy in range(3):
 for dx in range(3):q0=pad[dy:dy+700,dx:dx+1280];np.minimum(lo,q0,out=lo);np.maximum(hi,q0,out=hi)
flatmask=hm&(np.max(hi-lo,2)<=2);cells=set(map(tuple,np.argwhere(flatmask)));largest=0
while cells:
 todo=[cells.pop()];count=0
 while todo:
  y,x=todo.pop();count+=1
  for q0 in [(y-1,x),(y+1,x),(y,x-1),(y,x+1)]:
   if q0 in cells:cells.remove(q0);todo.append(q0)
 largest=max(largest,count)
seam={'exact':int(np.all(wide==rgb,2)[roi].sum()),'near':int(np.all(abs(wide-rgb)<=2,2)[roi].sum()),'gray':int(np.all(wide==96,2)[roi].sum()),'flat':int(flatmask.sum()),'largest':largest}
meaningful=rows['2']['same_PBR_relief_vs_flat_core']['max_channel_delta_gt8_fraction']>=.02
report={'actual_world':True,'source_and_patch_owner_verified':True,'native_geometry_verified':True,'close_visible_witness_at_least_2percent':meaningful,'visual_independent_review_required':True,'photoreal_acceptance':False,'edge_material_continuity_review_required':True,'pairs':rows,'seam':seam,'images':images}
(p/'r7-actual-verification.json').write_text(json.dumps(report,indent=2)+'\n')
assert seam['exact']<=100 and seam['near']<=200 and seam['gray']<=100 and seam['flat']<=200 and seam['largest']<=100,'R7 regressed prior accepted R5 daylight seam'
assert meaningful,'actual close same-material relief witness below 2% owner-core pixel difference; no visual benefit established'
print('A139_R7_ACTUAL_EXPOSED_SOIL_DETAIL_REVIEW_REQUIRED')
