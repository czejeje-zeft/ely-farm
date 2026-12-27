from PIL import Image,ImageEnhance
import numpy as np,subprocess,sys,os,tempfile
from pathlib import Path
# Intel Open Image Denoise RT filter, standalone official Linux release; only generated Cycles images.
for f in sys.argv[1:]:
 p=Path(f);im=Image.open(p).convert('RGB');arr=np.asarray(im).astype('<f4')/255;h,w=arr.shape[:2]
 with tempfile.TemporaryDirectory() as tmp:
  pf=Path(tmp)/'color.pfm';out=Path(tmp)/'out.pfm'
  with open(pf,'wb') as a:a.write(f'PF\n{w} {h}\n-1.0\n'.encode());a.write(arr[::-1].tobytes())
  subprocess.run(['/tmp/oidn/bin/oidnDenoise','-d','cpu','--ldr',str(pf),'--srgb','--quality','high','--threads','3','-o',str(out)],check=True,stdout=subprocess.DEVNULL)
  with open(out,'rb') as a:
   assert a.readline().strip()==b'PF';ww,hh=map(int,a.readline().split());sc=float(a.readline());data=np.frombuffer(a.read(),dtype='<f4' if sc<0 else '>f4').reshape(hh,ww,3)[::-1]
  res=Image.fromarray(np.uint8(np.clip(data*255+.5,0,255)))
  res.save(p,quality=95,optimize=True)
  print('Denoised',p,flush=True)
