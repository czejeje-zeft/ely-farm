from pathlib import Path
from PIL import Image
import json,struct,hashlib,io,sys
p=Path('assets/source-courtyard-a23');m=json.loads((p/'manifest.json').read_text());shared={r['file']:r for r in m['files'] if r['file'].startswith('a23-shared-')};before=0;after=0
test='--one' in sys.argv
for r in m['files']:
 if not r['file'].endswith('.glb') or (test and r['file']!='stone_01-v0-lod1.glb'):continue
 f=p/r['file'];b=f.read_bytes();l=struct.unpack_from('<I',b,12)[0];g=json.loads(b[20:20+l]);data=b[28+l:]
 if not any('bufferView' in im for im in g.get('images',[])):continue
 assert len(g['buffers'])==1
 normal_images=set()
 for material in g.get('materials',[]):
  if 'normalTexture' in material:normal_images.add(g['textures'][material['normalTexture']['index']]['source'])
 for i,im in enumerate(g.get('images',[])):
  if 'bufferView' not in im:continue
  view=g['bufferViews'][im['bufferView']];a=view.get('byteOffset',0);img=data[a:a+view['byteLength']];sha=hashlib.sha256(img).hexdigest();fmt='.png' if img[:4]==b'\x89PNG' else '.jpg';pic=Image.open(io.BytesIO(img));alpha='A' in pic.getbands() and pic.getchannel('A').getextrema()[0]<255
  role='normal' if i in normal_images else 'alpha' if alpha else 'material';name='a23-shared-'+sha[:20]+'-'+role+fmt;dest=p/name
  if not dest.exists():dest.write_bytes(img)
  assert hashlib.sha256(dest.read_bytes()).hexdigest()==sha
  shared[name]={'file':name,'sha256':sha,'source':'Byte-identical shared image extracted from verified source-model GLB','license':'CC0','alpha_mask':alpha,'normal_map':i in normal_images}
  im.pop('bufferView');im['uri']=name
 refs=set()
 for a in g['accessors']:
  if 'bufferView'in a:refs.add(a['bufferView'])
  if 'sparse'in a:refs.add(a['sparse']['indices']['bufferView']);refs.add(a['sparse']['values']['bufferView'])
 views=[];new_data=bytearray();mapidx={}
 for i in sorted(refs):
  v=g['bufferViews'][i].copy();start=v.get('byteOffset',0);d=data[start:start+v['byteLength']];v['byteOffset']=len(new_data);mapidx[i]=len(views);views.append(v);new_data.extend(d+b'\0'*((-len(d))%4))
 for a in g['accessors']:
  if 'bufferView'in a:a['bufferView']=mapidx[a['bufferView']]
  if 'sparse'in a:a['sparse']['indices']['bufferView']=mapidx[a['sparse']['indices']['bufferView']];a['sparse']['values']['bufferView']=mapidx[a['sparse']['values']['bufferView']]
 g['bufferViews']=views;g['buffers'][0]['byteLength']=len(new_data);j=json.dumps(g,separators=(',',':')).encode();j+=b' '*((-len(j))%4);new=struct.pack('<4sII',b'glTF',2,12+8+len(j)+8+len(new_data))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(new_data),b'BIN\0')+new_data
 before+=len(b);after+=len(new);r['pre_texture_sharing_sha256']=r['sha256'];r['sha256']=hashlib.sha256(new).hexdigest();r['derivative']=r.get('derivative','')+'; duplicate embedded texture bytes replaced with byte-identical shared relative image files; geometry untouched';f.write_bytes(new);print(f.name,len(b),len(new),flush=True)
m['files']=[r for r in m['files'] if not r['file'].startswith('a23-shared-')]+list(shared.values());m['shared_texture_bytes']=sum((p/name).stat().st_size for name in shared);(p/'manifest.json').write_text(json.dumps(m,indent=2)+'\n',encoding='utf-8');print('SHARE_TEXTURES',before,after,m['shared_texture_bytes'])
