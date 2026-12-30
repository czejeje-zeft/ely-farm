"""Actual graphical dry parity gate before whole-world candidate. Fail closed."""
import json,sys,pathlib,numpy as np
from PIL import Image
p=pathlib.Path(sys.argv[1]);r=json.loads((p/'tiny-proof.json').read_text())
assert r['actual_native'] and r['fixture_not_world'] and r['exact_r5_grid']['ok'] and r['wet_shader']['ok'] and r['probe_unchanged']
def image(n):
 a=np.array(Image.open(p/(n+'.png')).convert('RGB'),dtype=np.int16);assert a.shape==(700,1280,3);return a
base=image('exact-r5-original-dry');dry=image('wet-response-zero-dry');wet=image('wet-response-witness');restore=image('wet-response-dry-restored')
# Compare actual identical camera, same probe, no image processing or mask tricks.
d=np.abs(base-dry);back=np.abs(dry-restore)
# Ground pixels differ from flat background; exact fixture dry should be visible.
bg=base[0,0];ground=np.any(base!=bg,axis=2);assert ground.mean()>.15
luma=lambda a:a[ground]@np.array([.2126,.7152,.0722])
result={'dry_mean_abs':float(d.mean()),'dry_gt2_fraction':float(np.any(d>2,axis=2).mean()),'restore_mean_abs':float(back.mean()),'restore_gt2_fraction':float(np.any(back>2,axis=2).mean()),'ground_fraction':float(ground.mean()),'dry_luma':float(np.mean(luma(dry))),'wet_luma':float(np.mean(luma(wet))), 'wet_changed_fraction':float(np.any(np.abs(wet-dry)>4,axis=2)[ground].mean()),'wet_visible_ground_fraction':float(np.any(wet!=bg,axis=2).mean())}
result['ok']=result['dry_mean_abs']<=.05 and result['dry_gt2_fraction']<=.001 and result['restore_mean_abs']<=.05 and result['restore_gt2_fraction']<=.001 and result['wet_luma']<result['dry_luma']*.98 and result['wet_changed_fraction']>.10 and abs(result['wet_visible_ground_fraction']-result['ground_fraction'])<.002
(p/'tiny-score.json').write_text(json.dumps(result,indent=2))
assert result['ok'],result
print('A151_TINY_NATIVE_DRY_PARITY_WET_GATE_PASS',result)
