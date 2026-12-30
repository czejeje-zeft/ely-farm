import hashlib,json
from pathlib import Path
from PIL import Image
import numpy as np
from scipy.ndimage import distance_transform_edt
SRC=Path('a26-shared-9b80d530ea9c61a6c946-alpha.png')
assert hashlib.sha256(SRC.read_bytes()).hexdigest()=='9b80d530ea9c61a6c946ed14161f1a021ac11bf6065d079f610b9d4aac93be1b'
a=np.array(Image.open(SRC).convert('RGBA'))
opaque=a[:,:,3]>=250
# The first opaque pixel is often black in this exact source; choose valid inward
# opaque leaf chroma >2 pixels from the alpha edge, not its baked black outline.
mask=(distance_transform_edt(opaque)>2)&(np.max(a[:,:,:3],axis=2)>=15)
_,ix=distance_transform_edt(~mask,return_indices=True)
dist=distance_transform_edt(~opaque)
edit=(a[:,:,3]==0)&(dist<=128)
b=a.copy();b[edit,:3]=a[ix[0][edit],ix[1][edit],:3]
assert np.array_equal(a[:,:,3],b[:,:,3]) and np.array_equal(a[a[:,:,3]>0],b[a[:,:,3]>0]) and np.array_equal(a[~edit],b[~edit])
out=Path('island_tree_02-leaves-edge128-alphaexact.png');Image.fromarray(b).save(out,compress_level=9)
r={'source':str(SRC),'source_sha256':hashlib.sha256(SRC.read_bytes()).hexdigest(),'candidate':str(out),'candidate_sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'source_bytes':SRC.stat().st_size,'candidate_bytes':out.stat().st_size,'shape':list(a.shape),'edge_radius_px':128,'nearest_source_mask_alpha_gte':250,'nearest_opaque_seed_minimum_inset_px':2,'nearest_opaque_seed_minimum_rgb_max':15,'changed_only_alpha_zero':True,'all_alpha_exact':True,'all_alpha_positive_rgba_exact':True,'changed_pixels':int(np.any(a[:,:,:3]!=b[:,:,:3],axis=2).sum()),'candidate_region_pixels':int(edit.sum()),'geometry_unchanged':True,'no_rgb_tint':True}
Path('dilation-receipt.json').write_text(json.dumps(r,indent=2));print(r)
