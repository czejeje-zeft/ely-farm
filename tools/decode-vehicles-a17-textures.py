from pathlib import Path
import struct,json,subprocess,hashlib,sys
R=Path(__file__).resolve().parents[1];d=R/'assets/source-workshop-a17/vehicles';c=R/'assets/foliage-cache/workshop-a17/vehicles/ktx';c.mkdir(exist_ok=True)
g=Path(sys.argv[1]) if len(sys.argv)>1 else Path.home()/'ely-farm-tools/godot-4.8/engine/Godot_v4.8-stable_win64_console.exe'
m=json.loads((d/'manifest.json').read_text(encoding='utf-8'));items=[]
for r in m['files']:
 p=d/r['file'];b=p.read_bytes();n=struct.unpack_from('<I',b,12)[0];doc=json.loads(b[20:20+n]);data=b[28+n:];items.append((r,p,doc,data))
 for i,img in enumerate(doc['images']):
  if img.get('mimeType')!='image/ktx2':continue
  v=doc['bufferViews'][img['bufferView']];start=v.get('byteOffset',0);(c/f'{p.stem}-{i}.ktx2').write_bytes(data[start:start+v['byteLength']])
subprocess.run([str(g),'--headless','--path',str(R/'native'),'--script',str(R/'tools/decode-crop-a16-textures.gd'),'--',str(c)],check=True)
for r,p,doc,data in items:
 data=bytearray(data)
 for i,img in enumerate(doc['images']):
  if img.get('mimeType')!='image/ktx2':continue
  b=(c/f'{p.stem}-{i}.png').read_bytes();assert b[:8]==b'\x89PNG\r\n\x1a\n';img['bufferView']=len(doc['bufferViews']);img['mimeType']='image/png';doc['bufferViews'].append({'buffer':0,'byteOffset':len(data),'byteLength':len(b)});data.extend(b+b'\0'*((-len(b))%4))
 for tex in doc['textures']:
  if 'KHR_texture_basisu' in tex.get('extensions',{}):tex['source']=tex['extensions'].pop('KHR_texture_basisu')['source']
  if 'extensions' in tex and not tex['extensions']:tex.pop('extensions')
 for key in ['extensionsUsed','extensionsRequired']:
  if key in doc:
   doc[key]=[a for a in doc[key] if a!='KHR_texture_basisu']
   if not doc[key]:doc.pop(key)
 doc['buffers'][0]['byteLength']=len(data);j=json.dumps(doc,separators=(',',':')).encode();j+=b' '*((-len(j))%4);p.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(j)+8+len(data))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(data),b'BIN\0')+data);r['sha256']=hashlib.sha256(p.read_bytes()).hexdigest();r['derivative']+='; Basis KTX2 decoded by Godot into embedded PNG, alpha preserved';print('VEHICLE_NATIVE_TEXTURES_OK',p.name,p.stat().st_size)
(d/'manifest.json').write_text(json.dumps(m,indent=2)+'\n',encoding='utf-8')
