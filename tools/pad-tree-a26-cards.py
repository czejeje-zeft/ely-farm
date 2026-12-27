from pathlib import Path
from PIL import Image
from scipy.ndimage import distance_transform_edt
import numpy as np,json,hashlib
p=Path('assets/source-tree-a26');m=json.loads((p/'manifest.json').read_text(encoding='utf-8'))
for r in m['files']:
 if not r['file'].endswith('.png') or '-card-' not in r['file']:continue
 f=p/r['file'];im=np.array(Image.open(f).convert('RGBA'));mask=im[:,:,3]>220;img=im.copy();ix=distance_transform_edt(~mask,return_distances=False,return_indices=True);img[:,:,:3][~mask]=img[:,:,:3][tuple(ix[:,~mask])]
 r['actual_native_png_sha256']=r['sha256'];Image.fromarray(img).save(f,optimize=True);r['sha256']=hashlib.sha256(f.read_bytes()).hexdigest();r['derivative']='Actual native rendered card RGB edge pad only; exact original alpha unchanged';assert np.array_equal(im[:,:,3],img[:,:,3])
(p/'manifest.json').write_text(json.dumps(m,indent=2)+'\n',encoding='utf-8');print('A26_CARD_EDGE_PADDING_OK')
