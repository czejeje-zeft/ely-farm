import json,sys,pathlib,numpy as np
from PIL import Image
p=pathlib.Path(sys.argv[1]);r=json.loads((p/'renderer-observation.json').read_text())
assert r['source_arrival_still_false'] and r['canonical_animals']==206 and r['cow_count']==10 and r['dorper_count']==24 and r['source_no_global_edit']
def img(name):return np.asarray(Image.open(p/(name+'.png')).convert('RGB')).astype(np.int16)
def magenta(a):return (a[:,:,0]>200)&(a[:,:,1]<70)&(a[:,:,2]>200)
def stat(val):
 if not len(val):return None
 return {'n':int(len(val)),'mean_rgb':val.mean(0).tolist(),'median_rgb':np.median(val,axis=0).tolist(),'luma_p05_p50_p95_p99':np.quantile(val.mean(1),[.05,.5,.95,.99]).tolist(),'near_white_clip_n':int(np.count_nonzero(val.min(1)>240))}
out={'species':[],'neutral':[]}
gate=[]
for row in r['rows']:
 species=row['species'];m=magenta(img(species+'-owner-marker'));a,u,c=[img(species+'-source-'+x) for x in ['lit','unshaded','restored']]
 assert a.shape==u.shape==c.shape and m.shape==a.shape[:2]
 assert row['actual_lod']==0 and row['source_material_restored'] and row['unshaded_only_local_duplicate']
 assert row['actual_lighting']['renderer']=='gl_compatibility'
 assert int(m.sum())>=5000 and int(m.sum())==row['source_visibility']['mask']['count']
 # Pixels whose same actual mapped, unshaded input has texture contrast and is not display-clipped.
 src_white=m&(u.min(2)>=130)&(u.max(2)<=230)
 src_dark=m&(u.max(2)<=80)
 lit_clip=m&(a.min(2)>240);unlit_clip=m&(u.min(2)>240)
 change=np.abs(a.astype(float)-u);rest=np.abs(a.astype(float)-c)
 tex=img(row['native_material']['maps']['albedo_texture']['decoded_base_png'].removesuffix('.png'))
 out['species'].append({'species':species,'owner_n':int(m.sum()),'actual_decoded_source_atlas':stat(tex.reshape(-1,3)),'lit_owner':stat(a[m]),'unshaded_owner':stat(u[m]),'lit_clip_n':int(lit_clip.sum()),'unshaded_clip_n':int(unlit_clip.sum()),'lit_clip_with_unshaded_130_to_230_n':int((lit_clip&src_white).sum()),'unshaded_nonclipped_white_n':int(src_white.sum()),'lit_for_unshaded_nonclipped_white':stat(a[src_white]),'unshaded_for_nonclipped_white':stat(u[src_white]),'lit_for_unshaded_dark':stat(a[src_dark]),'unshaded_dark':stat(u[src_dark]),'owner_lit_unlit_mae':float(change[m].mean()),'owner_restore_mae':float(rest[m].mean()),'full_restore_mae':float(rest.mean()),'owner_restore_changed_pixels':int(np.count_nonzero(rest[m].max(1))),'full_restore_changed_pixels':int(np.count_nonzero(rest.max(2)))})
 gate.append(bool(np.array_equal(a,c)))
markers=img('neutral-owner-markers');lit=img('neutral-lit');unlit=img('neutral-unshaded');removed=img('neutral-removed');source=img('cow-source-restored')
mr,mg,mb=np.moveaxis(markers,2,0)
masks=[magenta(markers),(mr<70)&(mg>200)&(mb>200),(mr>200)&(mg<100)&(mb<70)]
# Require newly changed exact card pixels only; natural background colors excluded.
for i,m in enumerate(masks):
 m=m&(np.abs(markers-source).max(2)>8)&(np.abs(lit-source).max(2)>2)
 # Confirm owner marker not covering any actual cow owner pixel.
 overlap=int(np.count_nonzero(m&magenta(img('cow-owner-marker'))))
 out['neutral'].append({'linear_reflectance_nominal':r['neutral_calibration']['cards'][i]['linear_reflectance_nominal'],'srgb8':r['neutral_calibration']['cards'][i]['srgb8'],'owner_pixels':int(m.sum()),'cow_overlap_pixels':overlap,'lit':stat(lit[m]),'unshaded':stat(unlit[m])})
 gate.append(bool(m.sum()>300 and overlap==0))
out['neutral_removed_exact']=bool(np.array_equal(removed,source));gate.append(out['neutral_removed_exact'])
out['all_observation_gates']=all(gate)
(p/'renderer-pixel-observation.json').write_text(json.dumps(out,indent=2))
print(json.dumps(out))
assert all(gate),'Observation restoration/neutral owner visibility gate failed; no acceptance'
