"""Independent tiny exact A151 payload stage, no estate/815-manifest import or runtime change."""
import argparse,hashlib,json,subprocess,shutil,pathlib,zipfile
P=pathlib.Path
BASE='d57fd9e58dd77b5d502a79bb0fd5d5e581d05c79'
REF='f3e6a25fb6fc76feb56a4e90b8e0e988cd7de5cfa8cad52c5b054bf8be6e587d'
BIND='de1d98fbe136dccf7af4377286ac41bf36a6a7e5253ff6126692e0d24c3b593d'
RELEASE='51b78bc758f5759cbc8eaaab14e5cf4e8661717e265fdd760f5abf945f15b243'
F='qa/source-fixtures/a151-terrain-runtime'
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def main(repo,stage,release,out):
 repo=repo.resolve();stage=stage.resolve();out=out.resolve()
 assert stage.name=='a139-world-native-mobile-tiny' and not stage.exists() and not out.exists() and not out.is_relative_to(stage) and not stage.is_relative_to(repo)
 out.mkdir(parents=True);stage.mkdir(parents=True)
 paths={
 'native/terrain_a151_r5_native_adapter.gd':'56b9e07952e7116870950adef6ad9fe35e828e48',
 'native/terrain_a151_r5_runtime.gd':'820bde8a8f334ccd13fc5bc0bec13f6eb9af823b',
 'native/sim_historical_climate_s1.gd':'d5cda08e455dbb78dc184193c5973233b85ac495',
 F+'/extension-platform-manifest.json':'7399e5f841651a0bb7e6246f9d4a0ab12f09a528',
 F+'/accepted-binding.json':'569dbc94468a4ed22dedafd694df07a1f49f4301',
 F+'/prior-day-source.json':'4b557b32821adda22b3a90c7b8162d0739b2c3f7',
 F+'/stage_a139_world_r1.py':'211cdad5109cf4051dd5676bcfff887006b7c0f7',
 F+'/stage_a139_r2.py':'f2fce535a2ddd9bfc9e41a1fc267b636f1c36aae',
 F+'/bind_a139_world_candidate.py':'0a3301495ba8be89fba5b983f9ab3cf6141ef4e3',
 F+'/native/a151_exact_r5_wet_fixture.gd':'bc181dcf83c009fac05947379046489a5230731b',
 }
 for n,g in paths.items():
  assert subprocess.check_output(['git','hash-object',str(repo/n)],text=True).strip()==g,n
 prior=repo/F/'prior-day-source.json';accepted=repo/F/'accepted-binding.json'
 assert sha(prior)==REF and sha(accepted)==BIND
 src=json.loads(prior.read_text()); assert len(src['roles'])==17
 for role,v in src['roles'].items():
  path=v['path'];p=repo/'native'/path
  assert p.stat().st_size==v['bytes'] and sha(p)==v['raw_sha256'],role
  dest=stage/path;dest.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(p,dest)
 binding=out/'binding.json'
 for script,args in [('stage_a139_world_r1.py',[]),('stage_a139_r2.py',[]),('bind_a139_world_candidate.py',['--variant','r2','--color-mode','source-dry','--output',str(binding)])]:
  subprocess.run(['python',str(repo/F/script),'--stage',str(stage),'--world-source-receipt',str(prior),*args],check=True)
 assert sha(binding)==BIND and binding.read_bytes()==accepted.read_bytes()
 b=json.loads(binding.read_text());assert len(b['outputs'])==9
 dest=stage/'assets/terrain-a151';dest.mkdir(parents=True)
 raw={}
 for rel,h in b['outputs'].items():
  p=stage/rel;assert sha(p)==h
  target=dest/(p.name+'.bin');shutil.copy2(p,target)
  assert sha(target)==h;raw[target.name]={'sha256':h,'bytes':target.stat().st_size}
 assert sum(v['bytes'] for v in raw.values())==50074560
 for p in [prior,accepted]:shutil.copy2(p,dest/p.name)
 for p in ['a139-world-pilot','a139-pilot','a139-pilot-r2']:shutil.rmtree(stage/p)
 (stage/'source-stage-receipt.json').unlink()
 shutil.rmtree(stage/'assets/generated') # only disposable raw generation inputs
 climate={'era5-rasau-jaya-2020-2024.le18':'670729451f343a3de9d0e951ddc36d3ae06508ce60818d73650621f36bee6e70','era5-rasau-jaya-2025-guard.json':'98b8a0b92e21f88d13295377ce6ea7ef4df0dacbdc8c095c09e97abc382c4730'}
 for n,h in climate.items():
  p=repo/'native/assets/climate-s1'/n;assert sha(p)==h
  target=stage/'assets/climate-s1'/n;target.parent.mkdir(exist_ok=True);shutil.copy2(p,target)
 for n in ['terrain_a151_r5_native_adapter.gd','sim_historical_climate_s1.gd']:shutil.copy2(repo/'native'/n,stage/n)
 fixture=repo/'qa/source-fixtures/a151-mobile-terrain'
 for n in ['fixture.gd','fixture.tscn','project.godot']:shutil.copy2(fixture/n,stage/n)
 manifest=json.loads((repo/F/'extension-platform-manifest.json').read_text())
 assert sha(release)==RELEASE==manifest['zip_sha256'] and release.stat().st_size==manifest['zip_bytes']==45665295
 # Only exact Linux editor binary plus descriptor, icon and license. No APK or production export.
 ext={}
 with zipfile.ZipFile(release) as z:
  for n,v in manifest['files'].items():
   if n not in ['addons/terrain_3d/terrain.gdextension','addons/terrain_3d/bin/libterrain.linux.debug.x86_64.so','addons/terrain_3d/icons/terrain3d.svg','addons/terrain_3d/LICENSE.txt']:continue
   assert z.namelist().count(n)==1;data=z.read(n)
   assert len(data)==v['bytes'] and hashlib.sha256(data).hexdigest()==v['sha256']
   target=stage/n;target.parent.mkdir(parents=True,exist_ok=True);target.write_bytes(data)
   if target.suffix=='.so':target.chmod(0o755)
   ext[n]=v
 assert len(ext)==4
 e=stage/'.godot/extension_list.cfg';e.parent.mkdir(exist_ok=True);e.write_text('res://addons/terrain_3d/terrain.gdextension\n')
 (out/'stage-proof.json').write_text(json.dumps({'base':BASE,'fixture_not_world':True,'source_preimages':paths,'source_roles':17,'exact_binding':BIND,'exact_ref':REF,'raw':raw,'climate':climate,'platform_extension':ext,'release':RELEASE,'source_world_gate_unchanged':True},indent=2))
 print('A151_MOBILE_TINY_EXACT_STAGE_PASS')
if __name__=='__main__':
 p=argparse.ArgumentParser()
 for n in ['repo','stage','release','out']:p.add_argument('--'+n,type=P,required=True)
 a=p.parse_args();main(a.repo,a.stage,a.release,a.out)

