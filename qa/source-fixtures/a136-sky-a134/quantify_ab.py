"""Reads actual screenshots, no synthesis. Fixed mask from baseline avoids
selection bias. Tiny fixture uses upper 80%, world upper 38%. Gate not visual acceptance."""
import sys,json
from pathlib import Path
from PIL import Image
import numpy as np
p=Path(sys.argv[1]); proof=json.loads((p/'proof.json').read_text())
result={}
for row in proof['rows']:
 tag=row['tag']; a=np.asarray(Image.open(p/f'{tag}-before.png').convert('RGB'),np.float32); b=np.asarray(Image.open(p/f'{tag}-after.png').convert('RGB'),np.float32)
 assert a.shape==b.shape
 yy=np.indices(a.shape[:2])[0]; upper=yy<a.shape[0]*(.38 if proof['actual_world'] else .8)
 mask=upper&(a[:,:,2]>1.22*a[:,:,1])&(a[:,:,2]>1.6*a[:,:,0])&(a[:,:,2]>15)&(a[:,:,1]>3)
 gray=lambda x:x@np.array([.2126,.7152,.0722])
 diff=np.abs(a-b)
 r={'shape':list(a.shape),'sky_mask_pixels':int(mask.sum()),'full_mean_abs_rgb':float(diff.mean()),'full_max_abs_rgb':float(diff.max()),'full_changed_pixels':int((diff.max(2)>0).sum()),'upper_mean_abs_rgb':float(diff[upper].mean()),'upper_p95_abs_rgb':float(np.percentile(diff[upper],95))}
 if mask.sum()>0:
  r.update({'baseline_sky_median_rgb':np.median(a[mask],0).tolist(),'candidate_sky_median_rgb':np.median(b[mask],0).tolist(),'baseline_sky_median_luma':float(np.median(gray(a[mask]))),'candidate_sky_median_luma':float(np.median(gray(b[mask]))),'sky_luma_sd_before':float(np.std(gray(a[mask]))),'sky_luma_sd_after':float(np.std(gray(b[mask]))),'sky_delta_luma_p05_p50_p95':np.percentile(gray(b[mask])-gray(a[mask]),[5,50,95]).tolist()})
 # Night and overcast candidate is mathematically unchanged at exact gate;
 # actual world may have small temporal differences, quantify but do not hide.
 result[tag]=r
(p/'pixel-metrics.json').write_text(json.dumps(result,indent=2)+'\n')
print(json.dumps(result,indent=2))
