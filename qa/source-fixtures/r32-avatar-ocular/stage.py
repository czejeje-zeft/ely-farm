#!/usr/bin/env python3
"""Add QA files only after exact R26R2 source reconstruction, existing source guards intact."""
import argparse,hashlib,pathlib,shutil,subprocess,sys
p=argparse.ArgumentParser();p.add_argument('--native-stage',required=True,type=pathlib.Path);p.add_argument('--proof-out',required=True,type=pathlib.Path);a=p.parse_args()
here=pathlib.Path(__file__).resolve().parent;stage=a.native_stage.resolve()
expected={"assets/avatar-r21/Rocketbox.glb":"81c73ad1c31d6e7919d1f70dcd9dd99504bd9fbf6858e7b375d39d0f8d137c9b","assets/avatar-r26/R26R2-Near.glb":"2c9636da7c121f7599600605861984230f5017db053fe144f8a556270d268ce2","assets/avatar-r26/R26R2-Mid.glb":"dbfeb939f2fe0a781015eba1f093d8f778b860790bbcab05e523d6063e1ff6aa"}
a.proof_out.mkdir(parents=True,exist_ok=True)
for n,d in expected.items():
 f=stage/n;assert f.is_file() and not f.is_symlink() and hashlib.sha256(f.read_bytes()).hexdigest()==d,n
 subprocess.run([sys.executable,str(here/'verify_source_geometry.py'),'--source',str(f),'--out',str(a.proof_out/(f.stem+'-r32-source.json'))],check=True)
for p in (here/'native').glob('*'):
 f=stage/p.name;assert not f.exists() and p.is_file() and not p.is_symlink();shutil.copy2(p,f)
print("R32 exact source geometry gate + three QA files staged")
