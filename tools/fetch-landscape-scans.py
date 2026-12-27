
from pathlib import Path
import json,urllib.request,hashlib
root=Path.cwd()/'assets/source-materials'
root.mkdir(parents=True,exist_ok=True)
assets={'leafy_grass':('Charlotte Baglioni',2.0),'sparse_grass':('Amal Kumar',2.0),'mud_forest':('eye-candy.xyz',2.3)}
manifest={}
for name,(author,width) in assets.items():
    folder=root/name;folder.mkdir(exist_ok=True)
    api=f'https://api.polyhaven.com/files/{name}'
    with urllib.request.urlopen(urllib.request.Request(api,headers={"User-Agent":"ElyFarm/0.1 (https://github.com/czejeje-zeft/ely-farm; terrain asset lab)"}),timeout=25) as res:info=json.load(res)
    maps={}
    for key in ('Diffuse','nor_gl','Rough','Displacement'):
        item=info[key]['1k']['jpg'];url=item['url']
        assert url.startswith('https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/')
        path=folder/(key.lower()+'.jpg')
        if not path.exists() or hashlib.md5(path.read_bytes()).hexdigest()!=item['md5']:
            with urllib.request.urlopen(urllib.request.Request(url,headers={"User-Agent":"ElyFarm/0.1 (https://github.com/czejeje-zeft/ely-farm; terrain asset lab)"}),timeout=40) as res: data=res.read()
            assert len(data)==item['size'] and hashlib.md5(data).hexdigest()==item['md5'],(name,key)
            path.write_bytes(data)
        maps[key]={'path':str(path.relative_to(root)).replace('\\','/'),'url':url,'md5':item['md5'],'bytes':path.stat().st_size}
    manifest[name]={'author':author,'license':'CC0','source':'https://polyhaven.com/a/'+name,'physical_width_m':width,'maps':maps}
(root/'manifest.json').write_text(json.dumps(manifest,indent=2),encoding='utf-8')
print('Verified source scans:',list(manifest),sum(x['bytes'] for v in manifest.values() for x in v['maps'].values()),'bytes')

