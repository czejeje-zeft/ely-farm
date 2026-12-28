from pathlib import Path
import struct,json,io,hashlib
from PIL import Image
root=Path(__file__).resolve().parents[1];p=root/'qa/quality/M1/flagstone-a60/gl_compatibility';out=p.parent/'specimens';out.mkdir(exist_ok=True);manifest=[]
for src in sorted(p.glob('flagstone-*.glb')):
 raw=src.read_bytes();jl,jt=struct.unpack_from('<II',raw,12);doc=json.loads(raw[20:20+jl]);off=20+jl;bl,bt=struct.unpack_from('<II',raw,off);binary=raw[off+8:off+8+bl];imgs={i['bufferView']:i for i in doc.get('images',[]) if 'bufferView' in i};new=bytearray();orig_geo=hashlib.sha256();new_geo=hashlib.sha256()
 for k,bv in enumerate(doc['bufferViews']):
  data=binary[bv.get('byteOffset',0):bv.get('byteOffset',0)+bv['byteLength']];old=data
  if k in imgs:
   im=Image.open(io.BytesIO(data));rgba=im.convert('RGBA');assert rgba.getchannel('A').getextrema()==(255,255),'opaque stone source texture';buf=io.BytesIO();rgba.convert('RGB').save(buf,'JPEG',quality=94,subsampling=0,optimize=True);data=buf.getvalue();imgs[k]['mimeType']='image/jpeg'
  else:orig_geo.update(old);new_geo.update(data)
  while len(new)%4:new.append(0)
  bv['byteOffset']=len(new);bv['byteLength']=len(data);new.extend(data)
 while len(new)%4:new.append(0)
 assert orig_geo.hexdigest()==new_geo.hexdigest();doc['buffers'][0]['byteLength']=len(new);j=json.dumps(doc,separators=(',',':')).encode();j+=b' '*(-len(j)%4);blob=struct.pack('<4sII',b'glTF',2,12+8+len(j)+8+len(new))+struct.pack('<II',len(j),0x4E4F534A)+j+struct.pack('<II',len(new),0x004E4942)+new;dest=out/src.name;dest.write_bytes(blob);manifest.append({'file':dest.name,'original_bytes':len(raw),'bytes':len(blob),'sha256':hashlib.sha256(blob).hexdigest(),'geometry_sha256':new_geo.hexdigest(),'geometry_preserved':True});print(dest.name,len(raw),len(blob))
(out/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n',encoding='utf8')
