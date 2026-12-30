from pathlib import Path
import sys,json,hashlib
from PIL import Image
import numpy as np
paths=[Path(x) for x in sys.argv[1:]]
r=[json.loads((p/'renderer-receipt.json').read_text()) for p in paths]
assert len(r)==2
src=r[0];dst=r[1]
for row,method,driver in [(src,'gl_compatibility','opengl3'),(dst,'mobile','vulkan')]:
 assert row['device']['method']==method and row['device']['driver'].startswith(driver)
 assert any(a in row['device']['adapter'].lower() for a in ['llvmpipe','lavapipe'])
 assert row['source_only'] and row['actual_native'] and row['source_shader_restored'] and row['user_lock_unchanged'] and not row['actual_estate'] and row['wetness']==row['wind_strength']==0
 assert len(row['native_arrays'])==12 and len(row['textures'])==4 and len(row['captures'])==13 and len(row['panels'])==32
expected=json.loads((Path(__file__).parent/'expected-headless-receipt.json').read_text())
assert src['native_arrays']==dst['native_arrays']==expected['actual_native_arrays'],'decoded mesh or exact source arrays diverged'
assert src['textures']==dst['textures']==expected['textures'],'native imported texture bytes differ from exact source headless receipt'
assert src['textures']==dst['textures'],'native compressed texture bytes differ'
assert src['captures']==dst['captures'],'camera/lighting/mode/four-frame receipts differ'
assert src['viewport_msaa']==dst['viewport_msaa']==0 and src['scale']==dst['scale']==1. and src['tonemap_exposure']==dst['tonemap_exposure']==1.
assert src['panels']==dst['panels'],'swatch positions differ'
def read(p,f):
 a=np.array(Image.open(p/f).convert('RGB'))
 assert a.shape==(700,1280,3),f
 return a
def marker(a):return (a[:,:,0]>160)&(a[:,:,2]>160)&(a[:,:,1]<100)
def stats(a,mask):
 t=a[mask].astype(float);assert len(t)>0
 lum=t@np.array([.2126,.7152,.0722])
 return {'n':len(t),'median_rgb':np.median(t,axis=0).tolist(),'median_luma':float(np.median(lum))}
def diff(a,b,mask):return float(np.abs(a[mask].astype(float)-b[mask].astype(float)).mean())
# Actual shader branch marker and exact per-swatch pixel sample.
images=[read(p,'sampler-swatches.png') for p in paths];sw=[]
for row in src['panels']:
 x,y=[int(round(k)) for k in row['pixel']]
 vals=[np.median(a[y-3:y+4,x-3:x+4],axis=(0,1)).tolist() for a in images]
 if row['mode']==0:assert vals[0][0]>160 and vals[0][1]<100 and vals[1][1]>160 and vals[1][0]<100,vals
 sw.append(dict(row,compatibility_rgb=vals[0],mobile_rgb=vals[1]))
result=[]
for tier in range(3):
 masks=[marker(read(p,f'tier{tier}-marker.png')) for p in paths]
 assert all(m.sum()>100 for m in masks),tier
 common=masks[0]&masks[1];assert common.sum()>100
 modes=['unlit','both']+(['direct','ambient','both-repeat'] if tier==0 else [])
 rows=[]
 for mode in modes:
  a,b=[read(p,f'tier{tier}-{mode}.png') for p in paths]
  rows.append({'mode':mode,'compatibility':stats(a,common),'mobile':stats(b,common),'common_mae':diff(a,b,common)})
 aa=[diff(read(p,'tier0-both.png'),read(p,'tier0-both-repeat.png'),masks[i]) for i,p in enumerate(paths)] if tier==0 else None
 if aa is not None:assert max(aa)<=1.,f'non-deterministic repeated lighting capture {aa}'
 result.append({'tier':tier,'source_mask_pixels':[int(m.sum()) for m in masks],'common_iou':float(common.sum()/(masks[0]|masks[1]).sum()),'states':rows,'repeat_mae':aa})
out={'source_only':True,'actual_native_dual_renderer':True,'same_decoded_geometry_and_native_textures':True,'same_camera_light_receipts':True,'swatches':sw,'grass':result,'not_appearance_acceptance':True,'software_only_not_android':True,'marker_proxy_not_semantic':True}
(paths[1]/'renderer-cross-verify.json').write_text(json.dumps(out,indent=2))
print('A145_TRANSFER_SOURCE_PARITY_WITNESS_PASS',len(sw),len(result))
