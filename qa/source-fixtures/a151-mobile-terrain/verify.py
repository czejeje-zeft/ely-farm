"""Compare same-renderer actual dry/restored pixels and visible owner masks; no cross-renderer color-equality assertion."""
import hashlib,json,sys,pathlib,numpy as np
from PIL import Image
P=pathlib.Path
root=P(sys.argv[1]);rows={};masks={}
for method in ('gl_compatibility','mobile'):
 p=root/method;proof=json.loads((p/'proof.json').read_text())
 assert proof['actual_native'] and proof['renderer']==method and proof['fixture_not_world'] and proof['no_android_claim'] and proof['fixed_specimen_lighting'] and proof['exact_data_and_owner_restored'] and proof['no_source_appearance_edits']
 assert proof['driver']=='vulkan' if method=='mobile' else proof['driver'] in ('opengl3','opengl3_angle')
 assert 'llvmpipe' in proof['adapter'].lower(),proof['adapter']
 grid=proof['grid'];assert grid['ok'] and grid['regions']==4 and grid['collision_disabled'] and grid['texture_count']==3
 m=grid['metrics'];assert m['true_positive']==4237 and m['outer_full_cells']==3694 and m['exterior_grid_points']==3745 and m['visible_road_control_points']==143 and m['protected_core_visible_vertices']==0 and m['outer_cells_missing_corners']==0 and m['underlay_height_mismatches']==0 and m['false_negative']==m['false_positive']==0
 data=proof['gpu_data'];assert data['six_material_gpu_mips_exact'] and data['region_source_base_bytes_exact'] and len(data['assets'])==6 and len(data['regions'])==12
 assert all(v['source']['mips']==11 and len(v['source']['mip_sha'])==12 and v['source']['size']=='(2048, 2048)' for v in data['assets'].values())
 if method=='gl_compatibility':
  cal=proof['gl_calibration'];assert cal['ok'] and cal['actual_gpu_texels']==87381 and cal['bad_or_mismatched_texels']==cal['calibration_errors']==0
  assert data['gl_region_source_only'] and not data['region_gpu_bytes_exact']
  for asset in data['assets'].values():
   g=asset['gpu_evidence'];assert g['method']=='actual_gl_texelFetch_full_mips_calibrated' and g['gpu']['ok'] and g['gpu']['actual_gpu_texels']==5592405 and len(g['gpu']['mips'])==12 and g['gpu']['bad_or_mismatched_texels']==g['gpu']['calibration_errors']==0
  assert all(v['gpu_evidence']['method']=='gl_region_source_image_only_not_gpu_readback' for v in data['regions'].values())
 else:
  assert data['region_gpu_bytes_exact'] and not data['gl_region_source_only']
  assert all(v['gpu_evidence']['method']=='actual_rd_texture_get_data' and v['gpu_evidence']['gpu_sha']==v['source']['sha'] and v['gpu_evidence']['gpu_bytes']==v['source']['bytes'] for v in list(data['assets'].values())+list(data['regions'].values()))
 def im(n):
  x=np.array(Image.open(p/(n+'.png')).convert('RGB'),dtype=np.int16)
  assert x.shape==(700,1280,3);return x
 dry=im('original-dry');zero=im('override-zero-dry');wet=im('historical-wet');restore=im('restored-dry');restored=im('post-mask-restored-dry');mask=im('owner-mask')
 owner=(mask[:,:,0]>180)&(mask[:,:,2]>180)&(mask[:,:,1]<60)
 assert owner.mean()>.10, (method,owner.mean())
 masks[method]=owner
 diffs={}
 for n,v in [('zero',zero),('restore',restore),('mask_restore',restored)]:
  d=np.abs(v-dry)
  diffs[n]={'mean_abs':float(d.mean()),'gt2_fraction':float(np.any(d>2,axis=2).mean())}
  assert diffs[n]['mean_abs']<=.05 and diffs[n]['gt2_fraction']<=.001,(method,n,diffs)
 luma=lambda a:a[owner]@np.array([.2126,.7152,.0722])
 wet_change=float(np.any(np.abs(wet-zero)>4,axis=2)[owner].mean())
 dl=float(np.mean(luma(zero)));wl=float(np.mean(luma(wet)))
 assert wl<dl*.98 and wet_change>.10,(method,dl,wl,wet_change)
 rows[method]={'proof':proof,'owner_fraction':float(owner.mean()),'dry_restore':diffs,'wet_luma':wl,'dry_luma':dl,'wet_changed_fraction':wet_change,'png_sha256':{n:hashlib.sha256(f.read_bytes()).hexdigest() for f in p.glob('*.png') for n in [f.name]}}
 a,b=masks.get('gl_compatibility'),masks.get('mobile')
 if a is not None and b is not None:
  iou=float((a&b).sum()/(a|b).sum());assert iou>=.99,iou
  gl=rows['gl_compatibility']['proof']['gpu_data'];rd=rows['mobile']['proof']['gpu_data']
  assert {k:v['source'] for k,v in gl['assets'].items()}=={k:v['source'] for k,v in rd['assets'].items()}
  assert {k:v['base_sha'] for k,v in gl['regions'].items()}=={k:v['base_sha'] for k,v in rd['regions'].items()}
  (root/'comparison.json').write_text(json.dumps({'pass':True,'owner_mask_iou':iou,'cross_renderer_color_parity_not_asserted':True,'physical_android':False,'rows':rows},indent=2))
  print('A151_MOBILE_TINY_NATIVE_COMPARISON_PASS',iou)

