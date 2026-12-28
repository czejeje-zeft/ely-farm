"""Capture a lean native A51 dependency manifest only after a completed rendered route."""
from pathlib import Path
import hashlib,json,re
root=Path(__file__).resolve().parents[1]
src=root/'native'; qa=root/'qa/quality/M4/bikes-a51'
trace=qa/'actual-resource-trace-final2-local.txt'
text=trace.read_text(encoding='utf-8',errors='strict')
assert 'ESTATE_A51_BIKES_OK' in text and json.loads((qa/'wide/route.json').read_text(encoding='utf-8'))['rendered']
assert not re.search(r'SCRIPT ERROR|Parse Error|Error loading resource',text)
loaded=set(re.findall(r"Completed load for: 'res://([^']+)'",text))
loaded={x for x in loaded if not x.startswith('.godot/')}
assert all((src/x).is_file() for x in loaded)
base=json.loads((root/'tools/a49-lean-resource-manifest.json').read_text())
assets={x for x in loaded if x.startswith('assets/')} | set(base['assets'])
# Preserve all previously tested runtime assets; the new actual resource trace
# captures source vehicles, terrain, pond, pens, and dynamic crop geometry.
assert len(json.loads((qa/'wide/route.json').read_text(encoding='utf-8'))['bikes'])==4
scripts={x for x in loaded if x.endswith('.gd')} | set(base['scripts']) | {'estate_a51.gd','menu_a51.gd'}
shaders={x for x in loaded if x.endswith('.gdshader')} | set(base['shaders'])
classes={}
for path in src.glob('*.gd'):
    s=path.read_text(encoding='utf-8')
    m=re.search(r'^class_name\s+(\w+)',s,re.M)
    if m:classes[m[1]]=path.name
while True:
    before=len(scripts)+len(shaders)
    for x in list(scripts):
        s=(src/x).read_text(encoding='utf-8')
        scripts.update(classes[t] for t in re.findall(r'\b\w+\b',s) if t in classes)
        scripts.update(t for t in re.findall(r'res://([^"\s]+\.gd)',s) if (src/t).is_file())
        shaders.update(t for t in re.findall(r'res://([^"\s]+\.gdshader)',s) if (src/t).is_file())
    if before==len(scripts)+len(shaders):break
# No scene is instantiated from external strings in the Eco route beyond these.
data=set(base['data'])
data.update('assets/generated/world/'+x for x in ['animal-sites.json','special-sites.json','crop-sites.json','models/greenhouse-instances.json','models/farm-instances.json'])
data.add('assets/generated/world-plan.json')
data.update('assets/generated/'+x+'/manifest.json' for x in ['vehicle-lod-a51','helmet-a51','bike-a51-audio','car-a50-audio'])
data.update(['assets/generated/vehicles-a38/manifest.json','assets/generated/crop-a47-impostors/atlas.json','assets/generated/scooter-a48/manifest.json','assets/generated/crop-a44-native/manifest.json'])
data.update('assets/generated/foliage/'+x+s for x in ['fern','flower2'] for s in ['.bin','.json'])
assert all((src/x).is_file() for x in data)
d={'method':'Union of A49 package dependencies and exact loaded assets from rendered A51 native Eco route; transitive GDScript class refs and required non-resource data; package limited to Eco for unqualified profile safety','trace_sha256':hashlib.sha256(trace.read_bytes()).hexdigest(),'assets':sorted(assets),'scripts':sorted(scripts),'shaders':sorted(shaders),'data':sorted(data),'scenes':['estate_a51.tscn'],'startup':'menu_a51.tscn'}
(root/'tools/a51-lean-resource-manifest.json').write_text(json.dumps(d,indent=2)+'\n',encoding='utf-8')
print('A51_MANIFEST',len(assets),len(scripts),len(shaders),len(data),'MB',round(sum((src/x).stat().st_size for x in assets)/1e6,2))
