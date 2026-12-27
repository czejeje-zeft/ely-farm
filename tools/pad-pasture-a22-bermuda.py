from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt
O=Path('assets/source-pasture-a22');S=Path('native/assets/generated/plant-a12');base='bermuda-sward-0-near_grass_bermuda_01'
i=np.asarray(Image.open(S/(base+'_diff.png')).convert('RGBA')).copy();opaque=i[:,:,3]>220
ix=distance_transform_edt(~opaque,return_distances=False,return_indices=True)
i[:,:,:3][~opaque]=i[:,:,:3][tuple(ix[:,~opaque])]
Image.fromarray(i).save(O/'bermuda-dilated-alpha.png',optimize=True)
n=np.asarray(Image.open(S/(base+'_nor_gl.jpg')).convert('RGB')).copy();n[~opaque]=n[tuple(ix[:,~opaque])];Image.fromarray(n).save(O/'bermuda-dilated-normal.jpg',quality=94,subsampling=0)
print('BERMUDA_PADDED')
