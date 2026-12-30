import sys, pathlib as P, hashlib, json, shutil, re
repo=P.Path.cwd(); base=P.Path(__file__).parent; stage=P.Path(sys.argv[1]).resolve()
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def copy(src,dst,digest):
 assert sha(src)==digest,(str(src),sha(src),digest)
 dst.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(src,dst)
def exact_map(m):
 return {i['file']:i['sha256'] for i in m['files']}
if sys.argv[2]=='create':
 assert not stage.exists()
 stage.mkdir(parents=True)
 animal=exact_map(json.loads((repo/'assets/source-animals-a21/manifest.json').read_text()))
 for name in ['tevy-cow-lod0.glb','rigged-dorper-sheep-lod0.glb']:
  assert animal[name]=={'tevy-cow-lod0.glb':'8de128c79de1c3b15171422667392c0c2b7b1a9987f9c5641d7aa0e9fe39baa5','rigged-dorper-sheep-lod0.glb':'0871a1b7716e340063f4990b2e06343e4f10e00f0fbb49c9d4df2d6379a79b9d'}[name]
  copy(repo/'assets/source-animals-a21'/name,stage/'assets/generated/animals-a21'/name,animal[name])
 sky={'sky-a54':{'kloppenheim_03_puresky.hdr':'f906a7334e5d57007fa5516bd141df2ada8fdc3d2ba0c8bdf445d64f1bbb010a','overcast_soil_puresky.hdr':'5414e1ac0c35e451d28595b2a2cba05e2ca301fdeb755b0a469408443093dafc'},'sky-a121r2':{'qwantani_noon_diffuse_repaired.hdr':'83823110b04bd1b5c201400bd84a20cd0b77cb9964ffc72c83be40215b3b6009','kloofendal_48d_partly_cloudy_puresky.hdr':'5244534e9cf5b606f2ff513aa00ddb161b0a4826ffd88a0d3bd03ac29247d198'}}
 for folder,m in sky.items():
  for name,digest in m.items():copy(repo/'assets'/('source-'+folder)/name,stage/'assets/generated'/folder/name,digest)
 src=repo/'native/climate_sky_a121r2_photo_candidate.gdshader';assert sha(src)=='3e31234660d948271526e01f79a9eec137bf0d7d14b8ec8907728e6f29e99e1f'
 shutil.copyfile(src,stage/src.name);shutil.copyfile(repo/'animal-sites.json',stage/'animal-sites.json')
 for p in (base/'native').iterdir():shutil.copyfile(p,stage/p.name)
 shutil.copyfile(base/'source-receipt.json',stage/'source-receipt.json')
 print('TINY_LIVESTOCK_EXACT_SOURCE_STAGE')
elif sys.argv[2]=='tune':
 # Execute exact inherited gross import policy, no guessed import values.
 ns={'__file__':str(repo/'tools/prepare-playable-a106-lean.py'),'__name__':'fixture_policy'}
 exec((repo/'tools/prepare-playable-a106-lean.py').read_text(),ns);ns['tune_generic'](stage)
 # Force a new Godot-generated cache only, retain source and sidecars.
 assert stage.name.startswith('livestock-light-factorial') and stage!=repo
 if (stage/'.godot').exists():shutil.rmtree(stage/'.godot')
else:raise SystemExit('unknown stage operation')
