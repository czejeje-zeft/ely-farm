"""Measured actual matched images: mask from baseline only. Sky/cloud/body
are conservative image ROIs not semantic ground truth. Review image manually."""
import sys,json
from pathlib import Path
from PIL import Image
import numpy as np
p=Path(sys.argv[1]);proof=json.loads((p/'proof.json').read_text());assert proof['actual_world'] and proof['qa_only']
row=proof['rows'][0];a=np.asarray(Image.open(p/f"{row['tag']}-before.png").convert("RGB"),dtype=float);b=np.asarray(Image.open(p/f"{row['tag']}-after.png").convert("RGB"),dtype=float)
assert a.shape==b.shape==(720,1280,3)
gray=lambda x:x@np.array([.2126,.7152,.0722])
y,x=np.indices(a.shape[:2]);upper=y<.38*720;body=y>.65*720
blue=upper&(a[:,:,2]>1.22*a[:,:,1])&(a[:,:,2]>1.6*a[:,:,0])&(a[:,:,2]>15)&(a[:,:,1]>3)
# Upper near-neutral high-luma pixels, a conservative cloud proxy; not
# semantic cloud segmentation, may include roof/tree/fixture.
cloud_proxy=upper&(gray(a)>90)&((a.max(2)-a.min(2))<.22*np.maximum(a.max(2),1))
out={}
for name,mask in [('full',np.ones(a.shape[:2],bool)),('blue_sky_proxy',blue),('cloud_proxy',cloud_proxy),('lower_body_proxy',body)]:
 n=int(mask.sum());r={'pixels':n}
 if n:
  d=np.abs(a[mask]-b[mask]);l0=gray(a[mask]);l1=gray(b[mask]);r.update({'rgb_before':np.median(a[mask],axis=0).tolist(),'rgb_after':np.median(b[mask],axis=0).tolist(),'median_luma_before':float(np.median(l0)),'median_luma_after':float(np.median(l1)),'luma_delta_p05_p50_p95':np.percentile(l1-l0,[5,50,95]).tolist(),'mae_rgb':float(d.mean()),'p95_abs_rgb':float(np.percentile(d,95)),'changed_pixels':int((d.max(1)>0).sum())})
 out[name]=r
(p/'pixel-metrics.json').write_text(json.dumps(out,indent=2)+'\n');print(json.dumps(out,indent=2))
