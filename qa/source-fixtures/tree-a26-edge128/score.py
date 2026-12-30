# Source-only proxy coverage. No actual in-game acceptance.
import json
from pathlib import Path
import numpy as np
from PIL import Image
p=Path('fixture/out')
r=json.loads((p/'proof.json').read_text())
assert r['source_only'] and r['source_restored'] and r['shadow_original_texture_all']
captures=[x for x in r['records'] if 'capture' in x]
assert len(captures)==16
out=[]
for d in [9,16]:
 for model in ['eco','mid']:
  for aa in [0,1]:
   rows=[x for x in captures if x['distance']==d and x['model']==model and x['msaa']==aa]
   assert len(rows)==2 and rows[0]['camera']==rows[1]['camera'] and rows[0]['size']==rows[1]['size']==[1280,700]
   a,b=[np.array(Image.open(p/Path(x['capture']).name).convert('RGB')).astype(float) for x in rows]
   # Unique pink uniform sky, top canopy only. Different view distances handled as separate pairs.
   roi=np.s_[:350,150:1130]
   a,b=a[roi],b[roi]
   sky=np.median(a[:20,:50],axis=(0,1))
   ma=np.max(np.abs(a-sky),axis=2)>24;mb=np.max(np.abs(b-sky),axis=2)>24;q=ma&mb
   out.append(dict(distance=d,model=model,msaa=aa,source_coverage=float(ma.mean()),candidate_coverage=float(mb.mean()),mask_iou=float(q.sum()/max(1,(ma|mb).sum())),canopy_common_rgb_before=np.median(a[q],axis=0).tolist() if np.any(q) else [],canopy_common_rgb_after=np.median(b[q],axis=0).tolist() if np.any(q) else [],mae=float(np.abs(a[q]-b[q]).mean()) if np.any(q) else 0,manual_review_required=True))
print(json.dumps(out,indent=2))
