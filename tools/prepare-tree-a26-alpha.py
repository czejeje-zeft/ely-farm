from pathlib import Path
from scipy.ndimage import distance_transform_edt
from PIL import Image
import numpy as np,json,hashlib
base=Path.home()/'ely-farm-tools/tree-a26'
out=Path('assets/source-tree-a26');sources=json.loads((out/'source-manifest.json').read_text(encoding='utf-8'))
for source in sources:
 key=source['asset'];p=base/key;g=json.loads((p/(key+'_2k.gltf')).read_text(encoding='utf-8'));alpha_file=next(p.glob('leaves_alpha-official.*'))
 mask_im=Image.open(alpha_file).convert('L');leaf_images=[im for im in g['images'] if 'leaves_diff' in im.get('uri','')]
 assert leaf_images
 for im in leaf_images:
  f=p/im['uri'];rgb=np.array(Image.open(f).convert('RGB'));a=np.array(mask_im.resize((rgb.shape[1],rgb.shape[0])));valid=a>215
  ix=distance_transform_edt(~valid,return_distances=False,return_indices=True);rgb[~valid]=rgb[tuple(ix[:,~valid])];dest=f.with_suffix('.png');Image.fromarray(np.dstack([rgb,a])).save(dest,optimize=True);im['uri']=dest.relative_to(p).as_posix();im['mimeType']='image/png'
 for im in g['images']:
  if 'leaves_nor_gl' not in im.get('uri',''):continue
  f=p/im['uri'];n=np.array(Image.open(f).convert('RGB'));a=np.array(mask_im.resize((n.shape[1],n.shape[0])));valid=a>215
  ix=distance_transform_edt(~valid,return_distances=False,return_indices=True);n[~valid]=n[tuple(ix[:,~valid])];dest=f.parent/(f.stem+'-padded.png');Image.fromarray(n).save(dest,optimize=True);im['uri']=dest.relative_to(p).as_posix();im['mimeType']='image/png'
 for mat in g['materials']:
  if 'leav' in mat['name'].lower():mat['alphaMode']='MASK';mat['alphaCutoff']=.34;mat['doubleSided']=True
 (p/'masked.gltf').write_text(json.dumps(g),encoding='utf-8')
 print('A26_SOURCE_ALPHA_MASK_OK',key,flush=True)
