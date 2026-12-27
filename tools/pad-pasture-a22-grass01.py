from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt
O=Path('assets/source-pasture-a22');S=Path('assets/foliage-cache/grass_medium_01/textures')
im=np.asarray(Image.open(S/'grass_medium_01_diff_1k.png').convert('RGBA')).copy();opaque=im[:,:,3]>220;ix=distance_transform_edt(~opaque,return_distances=False,return_indices=True);im[:,:,:3][~opaque]=im[:,:,:3][tuple(ix[:,~opaque])];Image.fromarray(im).save(O/'grass01-dilated-alpha.png',optimize=True)
n=np.asarray(Image.open(S/'grass_medium_01_nor_gl_1k.jpg').convert('RGB')).copy();n[~opaque]=n[tuple(ix[:,~opaque])];Image.fromarray(n).save(O/'grass01-dilated-normal.jpg',quality=94,subsampling=0)
print('GRASS01_PADDED')
