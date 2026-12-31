#!/usr/bin/env python3
"""Copy only R31 QA files into a fully staged exact R30R2 world."""
import argparse, hashlib, pathlib, shutil
p=argparse.ArgumentParser()
p.add_argument('--native-stage',required=True,type=pathlib.Path)
a=p.parse_args()
here=pathlib.Path(__file__).resolve().parent
stage=a.native_stage.resolve()
assert stage.is_dir()
checks={
 'estate_r30_turn_world_qa.gd':'e1427ee0ddf3f8ec194044563de8fa04f11d1884521745d950b98323c88f93ce',
 'r30_camera_visibility.gd':'fa783744a40e94b7e8df082219c52d1843ce3144872167fb91f07f04125bbfbb',
 'assets/avatar-r21/Rocketbox.glb':'81c73ad1c31d6e7919d1f70dcd9dd99504bd9fbf6858e7b375d39d0f8d137c9b',
 'assets/avatar-r21/R21-Walk.tres':'2547da0fcc5cc7191503cc2ebb7c01b248ae8a160768c0ca2d0160dc3cbb3a7d',
 'assets/avatar-r26/R26R2-Near.glb':'2c9636da7c121f7599600605861984230f5017db053fe144f8a556270d268ce2',
 'assets/avatar-r30/R30-Turn.tres':'2844a79eb1ec98bbbdc0b3ae6d0c011d4ba43c6fc422a700e92eb262831297cd',
}
for n,digest in checks.items():
 q=stage/n
 assert q.is_file() and not q.is_symlink() and hashlib.sha256(q.read_bytes()).hexdigest()==digest,n
for q in sorted((here/'native').glob('*')):
 dest=stage/q.name
 assert q.is_file() and not q.is_symlink() and not dest.exists(),q
 shutil.copy2(q,dest)
print("R31 exact R30R2 dependency checks passed; three QA files staged only")
