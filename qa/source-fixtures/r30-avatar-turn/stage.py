#!/usr/bin/env python3
"""Materialize only exact R30 review fixture; no change to canonical R26 or production."""
import argparse,base64,hashlib,json,pathlib,shutil,zlib
p=argparse.ArgumentParser();p.add_argument('--native-stage',required=True,type=pathlib.Path);a=p.parse_args()
here=pathlib.Path(__file__).resolve().parent;stage=a.native_stage.resolve()
manifest=json.loads((here/'source-manifest.json').read_text())
actual={str(x.relative_to(here)) for x in here.rglob('*') if x.is_file() and x.name!='source-manifest.json'}
assert actual==set(manifest),sorted(actual^set(manifest))
for n,row in manifest.items():
 x=here/n;assert not x.is_symlink() and x.stat().st_size==row['bytes'] and hashlib.sha256(x.read_bytes()).hexdigest()==row['sha256'],n
parts=sorted(here.glob('turn.tres.zlib.b64.part*'));assert len(parts)==3
data=zlib.decompress(base64.b64decode(''.join(x.read_text().strip() for x in parts),validate=True))
sha='2844a79eb1ec98bbbdc0b3ae6d0c011d4ba43c6fc422a700e92eb262831297cd';assert len(data)==379214 and hashlib.sha256(data).hexdigest()==sha
assert (stage/'estate_r26r2_groom_world_qa.gd').is_file() and (stage/'r26_groom_diagnostic.gd').is_file()
assert hashlib.sha256((stage/'assets/avatar-r21/Rocketbox.glb').read_bytes()).hexdigest()=='81c73ad1c31d6e7919d1f70dcd9dd99504bd9fbf6858e7b375d39d0f8d137c9b'
assert hashlib.sha256((stage/'assets/avatar-r26/R26R2-Near.glb').read_bytes()).hexdigest()=='2c9636da7c121f7599600605861984230f5017db053fe144f8a556270d268ce2'
m=json.loads((stage/'a136-runtime-manifest.json').read_text());assert len(m['assets'])==815
for src in (here/'native').rglob('*'):
 if not src.is_file():continue
 dest=stage/src.relative_to(here/'native');assert not dest.exists(),dest;dest.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(src,dest)
dest=stage/'assets/avatar-r30/R30-Turn.tres';assert not dest.exists();dest.write_bytes(data)
print('R30_EXACT_TURN_STAGE',sha,len(data),'canonical assets',len(m['assets']))
