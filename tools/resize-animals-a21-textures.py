from pathlib import Path
from PIL import Image
import struct,json,io
d=Path('assets/source-animals-a21');m=json.loads((d/'manifest.json').read_text(encoding='utf-8'))
for r in m['files']:
 p=d/r['file'];b=p.read_bytes();n=struct.unpack_from('<I',b,12)[0];g=json.loads(b[20:20+n]);data=bytearray(b[28+n:]);size=4096 if 'full' in p.stem else 2048 if 'grab3d' in p.stem and 'lod0' in p.stem else 1024 if 'lod0' in p.stem else 512 if 'lod1' in p.stem else 256
 # Base colour may use JPEG when fully opaque. Keep normal and packed maps lossless.
 base=set()
 for mat in g.get('materials',[]):
  t=mat.get('pbrMetallicRoughness',{}).get('baseColorTexture')
  if t is not None:base.add(g['textures'][t['index']]['source'])
 for i,img in enumerate(g.get('images',[])):
  v=g['bufferViews'][img['bufferView']];start=v.get('byteOffset',0);im=Image.open(io.BytesIO(data[start:start+v['byteLength']])).convert('RGBA')
  if max(im.size)>size:im.thumbnail((size,size),Image.Resampling.LANCZOS)
  opaque=im.getchannel('A').getextrema()==(255,255);o=io.BytesIO()
  if opaque and i in base:im.convert('RGB').save(o,format='JPEG',quality=92 if size>=1024 else 87,subsampling=0);mime='image/jpeg'
  elif opaque:im.convert('RGB').save(o,format='PNG',optimize=True);mime='image/png'
  else:im.save(o,format='PNG',optimize=True);mime='image/png'
  new=o.getvalue();img['bufferView']=len(g['bufferViews']);img['mimeType']=mime;g['bufferViews'].append({'buffer':0,'byteOffset':len(data),'byteLength':len(new)});data.extend(new+b'\0'*((-len(new))%4))
 g['buffers'][0]['byteLength']=len(data);j=json.dumps(g,separators=(',',':')).encode();j+=b' '*((-len(j))%4);p.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(j)+8+len(data))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(data),b'BIN\0')+data)
