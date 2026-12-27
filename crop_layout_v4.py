from pathlib import Path
import numpy as np,json
p=Path(__file__).resolve().parent.parent/'estate-plan'/'agroforest07.py';ns={'__file__':str(p)}
exec(p.read_text().split('# Store updated points')[0],ns)
mask=ns['mask'];names=ns['names'];rng=np.random.default_rng(12627)
keys={'grass','legume','feedcrop','ubi','chili','beans','pumpkin','sela_feed','sela_food','solarforage','nursery'}
out=[]
for y in range(5,245,2):
 for x in range(5,395,2):
  kind=names[mask[y,x]]
  if kind not in keys:continue
  # Preserve exact cultivable raster, including buffers between solar footings and farm facilities.
  sub=mask[y:y+2,x:x+2];valid=np.vectorize(lambda i:names[i] in keys)(sub);n=int(valid.sum())
  if n<3:continue
  jx=float(rng.uniform(-.16,.16));jz=float(rng.uniform(-.16,.16))
  out.append([round(x+.95+jx,3),round(y+.95+jz,3),kind,round(.86+rng.random()*.10,3),round(rng.uniform(-.18,.18),3)])
Path('dist/crops-v4.js').write_text('export default '+json.dumps(out,separators=(',',':'))+';')
print('Visual crop cells',len(out))
