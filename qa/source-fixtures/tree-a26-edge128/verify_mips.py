import json,sys
from pathlib import Path
import numpy as np
from PIL import Image
p=Path(sys.argv[1])/'fixture/out';expected=json.loads((Path(__file__).parent/'pins.json').read_text())['expected_native_texture']
s=json.loads((p/'alpha-mip-receipt.json').read_text());c=json.loads((p/'dilated-mip-receipt.json').read_text());assert s['native']==c['native']==expected
rows=[]
for k in range(12):
 a=np.array(Image.open(p/f'alpha-mip-{k:02}.png').convert('RGBA'));b=np.array(Image.open(p/f'dilated-mip-{k:02}.png').convert('RGBA'))
 assert a.shape==b.shape and np.array_equal(a[:,:,3],b[:,:,3]),k
 q=a[:,:,3]>=87
 rows.append({'mip':k,'rgba_shape':a.shape,'alpha_exact':True,'coverage':float(q.mean()),'native_rgb_original':np.median(a[q,:3],axis=0).tolist() if np.any(q) else [],'native_rgb_dilation':np.median(b[q,:3],axis=0).tolist() if np.any(q) else []})
(p/'native-mip-comparison.json').write_text(json.dumps({'exact_native_texture':expected,'levels':rows},indent=2))
print('TREE_EDGE128_ALL_NATIVE_ALPHA_MIPS_EXACT',len(rows))
