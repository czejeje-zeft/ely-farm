from pathlib import Path
from PIL import Image
import numpy as np, json, hashlib, shutil
from scipy.ndimage import distance_transform_edt
import argparse
p=argparse.ArgumentParser();p.add_argument('--family',choices=['island_tree_01','island_tree_02'],required=True);p.add_argument('--source-dir',type=Path,required=True);p.add_argument('--out',type=Path,required=True);a=p.parse_args();FAMILY=a.family;R=a.out.resolve();SOURCE=a.source_dir.resolve();P=R/'import-pilot';P.mkdir(exist_ok=True)
manifest=json.loads((Path(__file__).resolve().parent/'family-source-manifest.json').read_text());receipt=json.loads((R/'family-bake-receipt.json').read_text());assert receipt['family']==FAMILY and receipt['source_sha_pins_exact'] and all(row['alpha_bytes_exact'] for row in receipt['rows'])
def dec(a):
 q=a.astype(np.float64)/255*2.-1;z=1-np.abs(q[:,:,:1])-np.abs(q[:,:,1:2]);t=np.maximum(-z,0);q+=np.where(q>=0,-t,t);n=np.concatenate([q,z],-1);return n/np.maximum(np.linalg.norm(n,axis=-1,keepdims=True),1e-9)
def enc(n):
 q=n[:,:,:2]/np.maximum(np.sum(abs(n),axis=-1,keepdims=True),1e-9);f=(1-abs(q[:,:,::-1]))*np.where(q>=0,1,-1);return (np.where(n[:,:,2:3]<0,f,q)*.5+.5)
def down(x,s):return x.reshape(1024//s,s,1024//s,s,*x.shape[2:]).mean((1,3))
(P/'project.godot').write_text('config_version=5\n[application]\nconfig/name="A26 Family Relit Card QA"\nconfig/features=PackedStringArray("4.8","GL Compatibility")\n[rendering]\nrenderer/rendering_method="gl_compatibility"\nrenderer/rendering_method.mobile="mobile"\ntextures/vram_compression/import_etc2_astc=true\n')
rows=[]
for i in range(4):
 orig=np.asarray(Image.open(R/f'normal-rough-leaf-{i}.png'));branch=np.asarray(Image.open(R/f'branch-weight-{i}.png'));n=dec(orig[:,:,:2]);theta=i*np.pi/2;c,s=np.cos(theta),np.sin(theta)
 rotated=np.stack([c*n[:,:,0]-s*n[:,:,2],n[:,:,1],s*n[:,:,0]+c*n[:,:,2]],axis=-1);q=np.round(enc(rotated)*255).astype(np.uint8);n=dec(q)
 legacy=np.asarray(Image.open(SOURCE/f'{FAMILY}-card-{i}.png').convert('RGBA'));a=legacy[:,:,3:4]/255.;x=np.stack([orig[:,:,2],orig[:,:,3],branch],axis=-1)
 normal_levels=[];rough_levels=[];weight_levels=[]
 for m in range(11):
  if m==0:qlevel=q.copy();level=x.copy()
  else:
   w=down(n*a,2**m);length=np.linalg.norm(w,axis=-1,keepdims=True);valid=length[:,:,0]>.00000001;assert valid.any();w/=np.maximum(length,1e-9);inds=distance_transform_edt(~valid,return_distances=False,return_indices=True);w[~valid]=w[tuple(inds[:,~valid])];qlevel=np.round(enc(w)*255).astype(np.uint8)
   cov=down(a,2**m);valid=cov[:,:,0]>0;v=down(x*a,2**m)/np.maximum(cov,1e-9);inds=distance_transform_edt(~valid,return_distances=False,return_indices=True);v[~valid]=v[tuple(inds[:,~valid])];level=np.clip(np.round(v),0,255).astype(np.uint8)
  normal_levels.append(qlevel.tobytes());rough_levels.append(level[:,:,0].tobytes());weight_levels.append(level[:,:,1:].tobytes())
  if m<=3:
   Image.fromarray(np.concatenate([qlevel,np.full(qlevel.shape[:2]+(1,),127,np.uint8)],axis=-1)).save(P/f'explicit-rg-{i}-m{m}.png')
   Image.fromarray(level).save(P/f'explicit-brdf-{i}-m{m}.png')
 for name,levels in [('rg',normal_levels),('rough',rough_levels),('weights',weight_levels)]:
  f=P/f'explicit-{name}-{i}.bin';f.write_bytes(b''.join(levels));rows.append({'view':i,'name':name,'size':f.stat().st_size,'sha256':hashlib.sha256(f.read_bytes()).hexdigest()})
 shutil.copy2(SOURCE/f'{FAMILY}-card-{i}.png',P/f'old-{i}.png');shutil.copy2(R/f'reflectance-{i}.png',P/f'albedo-{i}.png')
(R/'explicit-source-mip-recovery-receipt.json').write_text(json.dumps(rows,indent=2)+'\n')
print('RECOVERED_EXPLICIT_MIP_CHAINS',len(rows),sum(r['size'] for r in rows))
