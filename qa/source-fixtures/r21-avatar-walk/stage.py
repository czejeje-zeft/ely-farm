#!/usr/bin/env python3
"""Copy new-only opt-in R21 QA files into an already canonical staged R5 native project. Never updates production, never dispatches CI."""
import argparse,hashlib,json,pathlib,shutil,sys
ap=argparse.ArgumentParser();ap.add_argument('--native-stage',required=True);a=ap.parse_args();target=pathlib.Path(a.native_stage).resolve();source=pathlib.Path(__file__).parent/'native'
required={'estate_integrated_a124_farm_life_review.gd':'d87767fc285e037b02559044f088158445d9d12d','estate_player.gd':'fc2f5af9211da02c80829b9a886f86f1d5f55b1e','estate_player_a94_stable_blink.gd':'c969324abac9ec60a94c7b56742abb3591e5108c'}
def blob(p):
 b=p.read_bytes();return hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()
for n,h in required.items():
 p=target/n
 if not p.is_file() or blob(p)!=h:raise SystemExit('protected exact R5 stage source mismatch: '+n)
rec=json.loads((source/'assets/avatar-r21/R21-receipt.json').read_text());shas={'Rocketbox.glb':rec['asset_sha256'],'R21-Walk.tres':rec['walk_sha256']}
for n,h in shas.items():
 if hashlib.sha256((source/'assets/avatar-r21'/n).read_bytes()).hexdigest()!=h:raise SystemExit('candidate SHA mismatch: '+n)
paths=[p.relative_to(source) for p in source.rglob('*') if p.is_file()]
for p in paths:
 if (target/p).exists():raise SystemExit('refuse overwrite existing stage file: '+str(p))
for p in paths:
 out=target/p;out.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(source/p,out)
for n,h in required.items():assert blob(target/n)==h
print(json.dumps({'base':'2dec8ab1d2245c1d79e648ec31b449958afd55cb','protected_files':required,'added_only':[str(p) for p in paths],'canonical_stage_must_already_be_verified':True,'default_scene_unchanged':True,'dispatch':False},indent=2))
