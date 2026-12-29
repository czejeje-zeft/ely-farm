import argparse,hashlib,json,shutil
from pathlib import Path
p=argparse.ArgumentParser();p.add_argument('--stage',type=Path,required=True);a=p.parse_args()
src=Path(__file__).resolve().parent;stage=a.stage.resolve();assert stage.name.startswith('a131-native') and stage.is_dir() and not stage.is_relative_to(src)
m=json.loads((src/'manifest.json').read_text());paths=[]
for rel,x in m['files'].items():
    assert rel.startswith('native/')
    f=(src/rel).resolve();t=(stage/rel[7:]).resolve();assert f.is_relative_to(src) and t.is_relative_to(stage)
    assert not t.exists(),f'QA would overwrite staged source {t}'
    assert f.stat().st_size==x['bytes'] and hashlib.sha256(f.read_bytes()).hexdigest()==x['sha256']
    paths.append((f,t))
for f,t in paths:t.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(f,t)
print('A131_OPTIONAL_VISUAL_QA_STAGE_EXACT_PASS',len(paths))
