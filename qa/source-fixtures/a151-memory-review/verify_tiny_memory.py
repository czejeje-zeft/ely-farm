"""Fail-closed actual tiny memory pilot. Exact pixel equality, not visual tolerance."""
import pathlib,sys,json,hashlib
import numpy as np
from PIL import Image
p=pathlib.Path(sys.argv[1]);r=json.loads((p/'tiny-memory-owner.json').read_text());t=json.loads((p/'tiny-proof.json').read_text())
assert r['ok'] and t['actual_native'] and t['fixture_not_world'] and t['authoring_release_actual'] and t['source_rollback_and_resume_exact']
assert r['source_2d_rids'] and len(r['source_2d_rids'])==6 and r['live_weak_refs']==0 and r['authoring_count_before']==3 and r['authoring_count_after']==0
assert r['expected_release_texture_bytes']==134217720 and r['released_texture_bytes_immediate']>=125829120 and r['released_texture_bytes_final']>=125829120
assert r['calibration']['ok'] and r['calibration']['calibration_errors']==0 and r['calibration']['bad_or_mismatched_texels']==0
assert r['before_fixed_bank']==r['after_fixed_bank'] and r['fixed_state_exact'] and r['canonical_or_fixed_wetness_exact'] and r['no_update_texture_list_called'] and not r['compression']
pre=r['before_gpu_and_source_mips'];post=r['after_gpu_mips'];assert len(pre)==len(post)==6
n=0
for a,b in zip(pre,post):
 assert a['id']==b['id'] and a['kind']==b['kind'] and len(a['source_mips'])==12 and len(a['gpu']['mips'])==12 and a['image_bytes']==22369620
 assert a['gpu']==b['gpu'] and a['gpu']['ok'] and a['gpu']['bad_or_mismatched_texels']==0 and a['gpu']['actual_gpu_texels']==5592405
 n+=a['gpu']['actual_gpu_texels']
assert n==33554430
def img(n):
 f=p/(n+'.png');a=np.asarray(Image.open(f).convert('RGBA'));assert a.shape==(700,1280,4)
 return a,hashlib.sha256(f.read_bytes()).hexdigest()
pairs=[('wet-response-zero-dry','memory-dry-after'),('wet-response-witness','memory-wet-after'),('wet-response-dry-restored','memory-dry-restored-after'),('memory-dry-after','memory-resumed-dry')]
scores=[]
for a,b in pairs:
 x,ha=img(a);y,hb=img(b);d=np.abs(x.astype('int16')-y.astype('int16'))
 scores.append({'before':a,'after':b,'before_sha256':ha,'after_sha256':hb,'max_abs':int(d.max()),'mean_abs':float(d.mean()),'pixel_equal':bool(np.array_equal(x,y))})
 assert np.array_equal(x,y),scores[-1]
out={'actual_tiny_only':True,'native_all_mips_texels_exact':n,'authoring_weak_refs_dead':True,'released_texture_bytes':r['released_texture_bytes_final'],'exact_visual_pairs':scores,'no_compression_or_resolution_change':True,'no_estate_or_android_acceptance':True}
(p/'tiny-memory-score.json').write_text(json.dumps(out,indent=2)+'\n');print('A151_MEMORY_TINY_LOSSLESS_GPU_AND_PIXEL_PASS',n,r['released_texture_bytes_final'])
