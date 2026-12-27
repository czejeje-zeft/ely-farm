
from pathlib import Path
from io import BytesIO
import struct, json, hashlib, os
from PIL import Image

def compact_glb(path):
    data=path.read_bytes()
    assert data[:4]==b'glTF' and struct.unpack_from('<I',data,4)[0]==2
    jlen,jtype=struct.unpack_from('<II',data,12)
    assert jtype==0x4e4f534a
    j=json.loads(data[20:20+jlen])
    blen,btype=struct.unpack_from('<II',data,20+jlen)
    assert btype==0x004e4942
    blob=data[28+jlen:28+jlen+blen]
    views=j.get('bufferViews',[])
    assert len(j['buffers'])==1
    assert not any('EXT_meshopt_compression' in (v.get('extensions') or {}) for v in views)
    images={im['bufferView']:im for im in j.get('images',[]) if 'bufferView' in im}
    chunks=[];offset=0;before={};after={}
    for i,v in enumerate(views):
        assert v.get('buffer',0)==0
        raw=blob[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']]
        if i in images:
            im=Image.open(BytesIO(raw))
            if max(im.size)>512:
                im.thumbnail((512,512),Image.Resampling.LANCZOS)
                f=BytesIO()
                mime=images[i].get('mimeType','')
                if mime=='image/jpeg':
                    im.convert('RGB').save(f,format='JPEG',quality=86,subsampling=0,optimize=True)
                elif mime=='image/png':
                    im.save(f,format='PNG',optimize=True)
                else:
                    f.write(raw)
                if len(f.getvalue())<len(raw): raw=f.getvalue()
        else:
            before[i]=hashlib.sha256(raw).hexdigest()
        pad=(-offset)%4
        chunks.append(b'\0'*pad);offset+=pad
        v['byteOffset']=offset;v['byteLength']=len(raw);chunks.append(raw);offset+=len(raw)
        if i not in images: after[i]=hashlib.sha256(raw).hexdigest()
    assert before==after
    packed=b''.join(chunks)
    j['buffers'][0]['byteLength']=len(packed)
    packed+=b'\0'*((-len(packed))%4)
    js=json.dumps(j,separators=(',',':'),ensure_ascii=False).encode()
    js+=b' '*((-len(js))%4)
    out=struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(packed))+struct.pack('<II',len(js),0x4e4f534a)+js+struct.pack('<II',len(packed),0x004e4942)+packed
    if len(out)>=len(data):return len(data),len(data)
    tmp=path.with_suffix('.texture.tmp');tmp.write_bytes(out)
    os.replace(tmp,path)
    return len(data),len(out)

if __name__=='__main__':
    root=Path(__file__).resolve().parents[1]
    folder=root/'dist/models/preview-candidate'
    manifest=folder/'manifest.json'
    doc=json.loads(manifest.read_text(encoding='utf-8'))
    for asset in doc['assets']:
        f=folder/(asset['name']+'.glb')
        old,new=compact_glb(f)
        asset['bytes']=new;asset['previewTextureMax']=512
        print(f.name,old,new)
    manifest.write_text(json.dumps(doc,indent=2),encoding='utf-8')

