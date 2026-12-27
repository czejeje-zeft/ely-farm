import struct,json,io,subprocess,os
from pathlib import Path
from PIL import Image
R=Path('/tmp/estate-v5/raw-models');O=Path('dist/models/v5');O.mkdir(parents=True,exist_ok=True);T=Path('/tmp/estate-v5/packed-inputs');T.mkdir(exist_ok=True)
PACK='/tmp/estate-v5/opt/node_modules/.bin/gltfpack'
def textures(src,dest,size):
 data=src.read_bytes();magic,ver,total,jlen,jtype=struct.unpack_from('<4s4I',data);assert magic==b'glTF';j=json.loads(data[20:20+jlen]);blen,btype=struct.unpack_from('<2I',data,20+jlen);b=data[28+jlen:28+jlen+blen];views=j['bufferViews'];imvs={im['bufferView']:im for im in j.get('images',[]) if 'bufferView' in im}
 out=bytearray()
 for i,v in enumerate(views):
  old=v.get('byteOffset',0);length=v['byteLength'];part=b[old:old+length]
  if i in imvs:
   im=imvs[i]
   try:
    a=Image.open(io.BytesIO(part));a.thumbnail((size,size),Image.Resampling.LANCZOS);f=io.BytesIO()
    alpha=('A' in a.getbands() and a.getchannel('A').getextrema()[0]<255)
    if alpha:a.convert('RGBA').save(f,format='PNG',optimize=True);im['mimeType']='image/png'
    else:a.convert('RGB').save(f,format='JPEG',quality=87,optimize=True);im['mimeType']='image/jpeg'
    part=f.getvalue()
   except Exception as e: print(src.name,'image',i,e,flush=True)
  while len(out)%4:out.append(0)
  v['byteOffset']=len(out);v['byteLength']=len(part);out.extend(part)
 while len(out)%4:out.append(0)
 j['buffers'][0]['byteLength']=len(out);js=json.dumps(j,separators=(',',':')).encode()
 while len(js)%4:js+=b' '
 dest.write_bytes(struct.pack('<4s4I',b'glTF',2,28+len(js)+len(out),len(js),0x4e4f534a)+js+struct.pack('<2I',len(out),0x004e4942)+out)
def build(name,src,texture_size,ratio):
 inp=T/(name+'.glb');textures(src,inp,texture_size)
 # Meshopt compressed display file; non-compressed geometry counterpart for offline actual rendering.
 args=[PACK,'-i',str(inp),'-o',str(O/(name+'.glb')),'-cc','-ce','ext','-mi','-vp','16','-vt','14']
 if ratio<1:args+=['-si',str(ratio)]
 subprocess.run(args,check=True,stdout=subprocess.DEVNULL)
 print(name,(O/(name+'.glb')).stat().st_size,flush=True)
names=os.getenv('MODELS','').split(',') if os.getenv('MODELS') else None
for k in ['home','greenhouse','farm']:
 if not names or k in names:build(k,R/(k+'.glb'),1024,1)
for k in ['cow','sheep','duck','hen','goose','turkey','tractor','banana','bamboo','palm','corn']:
 if not names or k in names:
  src=R/'animals-plants'/(k+'.glb')
  if src.exists():build(k,src,512 if k in ('cow','sheep','duck','hen','goose','turkey') else 768, .32 if k in ('sheep','duck','hen','goose','turkey','bamboo') else .6 if k=='tractor' else 1)
