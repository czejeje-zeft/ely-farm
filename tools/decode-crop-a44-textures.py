from pathlib import Path
import struct,json,subprocess,hashlib,io
from PIL import Image
r=Path(__file__).resolve().parents[1];d=r/'assets/source-crop-a44-native';c=r/'native-build/a44-ktx';c.mkdir(parents=True,exist_ok=True)
g=Path.home()/'ely-farm-tools/godot-4.8/engine/Godot_v4.8-stable_win64_console.exe'
manifest=json.loads((d/'manifest.json').read_text());items=[]
for item in manifest['entries']:
 p=d/item['file'];b=p.read_bytes();assert hashlib.sha256(b).hexdigest()==item['sha256']
 n=struct.unpack_from('<I',b,12)[0];doc=json.loads(b[20:20+n]);data=b[28+n:];items.append((item,p,doc,data))
 for i,img in enumerate(doc.get('images',[])):
  if img.get('mimeType')!='image/ktx2':continue
  v=doc['bufferViews'][img['bufferView']];start=v.get('byteOffset',0);(c/f'{p.stem}-{i}.ktx2').write_bytes(data[start:start+v['byteLength']])
subprocess.run([str(g),'--headless','--path',str(r/'native'),'--script',str(r/'tools/decode-crop-a16-textures.gd'),'--',str(c)],check=True)
for item,p,doc,raw in items:
 data=bytearray(raw)
 for i,img in enumerate(doc.get('images',[])):
  if img.get('mimeType')!='image/ktx2':continue
  im=Image.open(c/f'{p.stem}-{i}.png');limit=[2048,1024,512][item['lod']]
  im.thumbnail((limit,limit),Image.Resampling.LANCZOS);out=io.BytesIO();im.save(out,format='PNG',optimize=True);b=out.getvalue()
  img['bufferView']=len(doc['bufferViews']);img['mimeType']='image/png';doc['bufferViews'].append({'buffer':0,'byteOffset':len(data),'byteLength':len(b)});data.extend(b+b'\0'*((-len(b))%4))
 for tex in doc.get('textures',[]):
  if 'KHR_texture_basisu' in tex.get('extensions',{}):tex['source']=tex['extensions'].pop('KHR_texture_basisu')['source']
  if 'extensions' in tex and not tex['extensions']:tex.pop('extensions')
 for key in ['extensionsUsed','extensionsRequired']:
  if key in doc:
   doc[key]=[x for x in doc[key] if x!='KHR_texture_basisu']
   if not doc[key]:doc.pop(key)
 doc['buffers'][0]['byteLength']=len(data);j=json.dumps(doc,separators=(',',':')).encode();j+=b' '*((-len(j))%4)
 p.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(j)+8+len(data))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(data),b'BIN\0')+data)
 item['sha256']=hashlib.sha256(p.read_bytes()).hexdigest();item['bytes']=p.stat().st_size;item['derivative']+='; actual Godot KTX2 decode embedded PNG, alpha preserved, per-LOD max texture sizes 2048/1024/512';print('A44_NATIVE_TEXTURE',p.name,item['bytes'])
(d/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
