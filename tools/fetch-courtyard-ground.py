from pathlib import Path
import json,urllib.request,zipfile,io,hashlib
from PIL import Image
root=Path(__file__).resolve().parents[1]
out=root/'assets/source-courtyard-ground';out.mkdir(exist_ok=True)
headers={'User-Agent':'ElyFarm/0.3 (native courtyard material comparison)'}
def get(url):
    with urllib.request.urlopen(urllib.request.Request(url,headers=headers),timeout=90) as r:return r.read()
manifest={}
for name,width,method in [('Grass005',1.4,'procedural with bitmap elements; 1.4m comparison tile assumed'),('Ground037',2.1,'photogrammetry; API dimensionX 210cm')]:
    api='https://ambientcg.com/api/v2/full_json?include=downloadData&id='+name
    data=json.loads(get(api))['foundAssets'][0]
    assert data['assetId']==name
    files=data['downloadFolders']['default']['downloadFiletypeCategories']['zip']['downloads']
    spec=next(f for f in files if f['attribute']=='1K-JPG')
    url=spec['fullDownloadPath'];assert url.startswith('https://ambientcg.com/get?file=')
    b=get(url);assert len(b)==spec['size']
    z=zipfile.ZipFile(io.BytesIO(b));assert z.testzip() is None
    folder=out/name;folder.mkdir(exist_ok=True)
    maps={}
    for key,tag in [('diffuse','Color'),('nor_gl','NormalGL'),('rough','Roughness'),('displacement','Displacement')]:
        candidates=[f for f in z.namelist() if f.lower().endswith(('.jpg','.jpeg','.png','.tif')) and ('_'+tag+'.').lower() in f.lower()]
        assert len(candidates)==1,(name,key,z.namelist())
        bit=z.read(candidates[0]);im=Image.open(io.BytesIO(bit))
        # Keep original map bytes and extension where practical; heights are
        # normalized to grayscale PNG if source format differs.
        ext=Path(candidates[0]).suffix.lower()
        if ext in ('.jpg','.jpeg','.png'):
            p=folder/(key+ext);p.write_bytes(bit)
        else:
            p=folder/(key+'.png');im.save(p)
        entry={'path':str(p.relative_to(out)).replace(chr(92),'/'),'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'source_file':Path(candidates[0]).name}
        if name=='Grass005' and key in {'diffuse','nor_gl','rough'}:
            existing=root/'dist/textures'/{'diffuse':'lawn_v5_diff.jpg','nor_gl':'lawn_v5_normal.jpg','rough':'lawn_v5_rough.jpg'}[key]
            if hashlib.sha256(existing.read_bytes()).hexdigest()==entry['sha256']:
                entry['repo_path']=str(existing.relative_to(root)).replace(chr(92),'/');entry.pop('path');p.unlink()
        maps[key]=entry
    manifest[name]={'source':'https://ambientcg.com/view?id='+name,'license':'CC0','archive_url':url,'archive_sha256':hashlib.sha256(b).hexdigest(),'archive_bytes':len(b),'width_m':width,'method':method,'maps':maps}
    print(name,'maps',list(maps),'archive verified length + ZIP CRC',len(b),flush=True)
(out/'manifest.json').write_text(json.dumps(manifest,indent=2),encoding='utf-8')
