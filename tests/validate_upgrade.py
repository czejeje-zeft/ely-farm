from pathlib import Path
import hashlib, json, struct, re
root=Path(__file__).resolve().parents[1]
up=root/'dist/models/upgrade'
js=(root/'dist/upgrades.js').read_text()
files=sorted(up.glob('*.glb'))
assert len(files)==22, len(files)
results=[]
for f in files:
    with f.open('rb') as h:
        head=h.read(20)
        magic,version,size,n,typ=struct.unpack('<4sIIII',head)
        assert magic==b'glTF' and version==2 and size==f.stat().st_size and typ==0x4e4f534a, f
        assert size<100_000_000, f
        j=json.loads(h.read(n))
        assert j.get('meshes') and j.get('nodes'), f
        assert f.stem in js, f
        assert all('uri' not in im or im['uri'].startswith('data:') for im in j.get('images',[])),f
        assert all('uri' not in buf or buf['uri'].startswith('data:') for buf in j['buffers']),f
        results.append({'name':f.name,'size':size,'meshes':len(j['meshes']),'nodes':len(j['nodes'])})
out={'validated_glbs':results,'count':len(results),'bytes':sum(x['size'] for x in results),'scope':'header, JSON, self-contained assets, under 100 MB, runtime filename reference; not visual validation'}
print(json.dumps(out,indent=2))
