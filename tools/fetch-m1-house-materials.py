from pathlib import Path
import json,urllib.request,hashlib
root=Path(__file__).resolve().parents[1];out=root/'assets/source-house-materials';out.mkdir(exist_ok=True)
headers={'User-Agent':'ElyFarm/0.4 (https://github.com/czejeje-zeft/ely-farm; PBR materials)'}
def get(url):
    with urllib.request.urlopen(urllib.request.Request(url,headers=headers),timeout=90) as f:return f.read()
manifest={}
for name in ['wood_floor_deck','brown_planks_08','rock_wall_14','rock_01']:
    d=json.loads(get('https://api.polyhaven.com/files/'+name))
    info=json.loads(get('https://api.polyhaven.com/info/'+name))
    rootdir=out/name;rootdir.mkdir(exist_ok=True);files={}
    for k in ['Diffuse','nor_gl','Rough','Displacement','AO']:
        sz='2k' if k in ('Diffuse','nor_gl') else '1k'
        source=d[k][sz]['jpg'];assert source['url'].startswith('https://dl.polyhaven.org/file/ph-assets/')
        target=rootdir/(k.lower()+'.jpg')
        if not target.exists() or hashlib.md5(target.read_bytes()).hexdigest()!=source['md5']:
            b=get(source['url']);assert len(b)==source['size'] and hashlib.md5(b).hexdigest()==source['md5'];target.write_bytes(b)
        files[k]={'file':target.name,'sha256':hashlib.sha256(target.read_bytes()).hexdigest(),'md5':source['md5'],'size':source['size']}
        print('VERIFIED',name,k,source['size'],flush=True)
    manifest[name]={'source':'https://polyhaven.com/a/'+name,'license':'CC0','authors':info.get('authors',{}),'dimensions':info.get('dimensions'),'maps':files}
(out/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('HOUSE_MATERIALS_READY')
