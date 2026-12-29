"""Only 25 map imports, same original materializer and generic policy.
Source materializer writes to a disposable CI checkout, never imports full estate.
"""
import argparse,hashlib,importlib.util,json,pathlib,re,shutil
P=pathlib.Path
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def copy(src,dst):
 assert src.is_file(),src;dst.parent.mkdir(parents=True,exist_ok=True)
 shutil.copy2(src,dst);assert sha(src)==sha(dst)
def main(repo,stage,phase):
 repo=repo.resolve();stage=stage.resolve();native=repo/'native';assert not stage.is_relative_to(repo) and stage.name=='a138-tiny-native'
 fixture=repo/'qa/source-fixtures/a138-causal';ref=json.loads((fixture/'r4-native-texture-receipt.json').read_text())
 m=json.loads((repo/'tools/a136-lean-resource-manifest.json').read_text())
 tex=[x['image']['path'].removeprefix('res://') for x in ref['textures'] if x['image']['path']]
 assert len(tex)==len(set(tex))==25 and set(tex)<=set(m['assets'])
 raw='assets/landscape-a125/lawn_a125_normal_rough_ao.bin';shaders=['estate_a125r2_lawn_pbr_candidate.gdshader','estate_terrain_a74.gdshader']
 assert sha(native/raw)=='4617709e1d09f6cb11ca6b33b13d2d1680004a588cd66d2cd4f5d1bf1c6a9f58' and (native/raw).stat().st_size==3457658
 assert sha(native/shaders[0])==ref['sha256']=='f4e3780f22b81b6ebdc594d93af21d516f31a2150539bb278f26611297ddbcc7'
 assert sha(native/shaders[1])=='a4d8696beba4b76c17a914c663c866e606d0c2b4b7286947022fd499975297d9'
 if phase=='copy':
  assert not stage.exists();stage.mkdir(parents=True)
  for p in tex+[raw]+shaders:
   copy(native/p,stage/p);imp=native/(p+'.import')
   if imp.exists():copy(imp,stage/(p+'.import'))
  for x in fixture.iterdir():
   if x.suffix in ('.gd','.tscn','.json'):copy(x,stage/x.name)
  copy(repo/'qa/source-fixtures/a136-terrain-r2/terrain_sampler_a136.gd',stage/'terrain_sampler_a136.gd')
  src=(native/'project.godot').read_text()
  rendering=re.search(r'(?ms)^\[rendering\]\s*\n(.*?)(?=^\[|\Z)',src).group(1)
  display=re.search(r'(?ms)^\[display\]\s*\n(.*?)(?=^\[|\Z)',src).group(1)
  assert 'renderer/rendering_method="gl_compatibility"' in rendering and 'textures/vram_compression/import_etc2_astc=true' in rendering
  (stage/'project.godot').write_text('config_version=5\n[application]\nconfig/name="A138 actual diagnostic only"\nconfig/features=PackedStringArray("4.8", "GL Compatibility")\n[display]\n'+display+'\n[rendering]\n'+rendering)
 elif phase=='feedback':
  # Second original materialization tunes generated .import sidecars only.
  for p in tex:
   assert p.startswith('assets/generated/') and sha(native/p)==sha(stage/p)
   copy(stage/(p+'.import'),native/(p+'.import'))
 elif phase=='sync':
  for p in tex:
   assert sha(native/p)==sha(stage/p);copy(native/(p+'.import'),stage/(p+'.import'))
 elif phase=='tune':
  spec=importlib.util.spec_from_file_location('policy',repo/'tools/prepare-playable-a106-lean.py')
  mod=importlib.util.module_from_spec(spec);spec.loader.exec_module(mod);mod.tune_generic(stage)
 elif phase=='verify':
  rows={}
  for p in tex+[raw]+shaders:
   assert sha(native/p)==sha(stage/p),p
   row={'raw_sha256':sha(stage/p),'bytes':(stage/p).stat().st_size}
   if p in tex:
    imp=stage/(p+'.import');s=imp.read_text();row['import_sha256']=sha(imp)
    paths=re.findall(r'(?m)^path(?:\.[^=]+)?="res://([^"]+)"$',s)
    assert paths and all((stage/x).is_file() for x in paths),p
    row['payloads']={x:sha(stage/x) for x in paths}
    mode=0 if 'displacement' in p.lower() else 2
    assert f'compress/mode={mode}' in s and 'process/size_limit=2048' in s,p
    if mode==2:assert 'mipmaps/generate=true' in s and 'compress/high_quality=false' in s and 'detect_3d/compress_to=0' in s,p
   rows[p]=row
  (stage/'source-stage-receipt.json').write_text(json.dumps({'source_materializer_sha':sha(repo/'tools/stage-native-assets.py'),'generic_policy_sha':sha(repo/'tools/prepare-playable-a106-lean.py'),'source_stage':rows,'actual_imported_runtime_parity_required':True},indent=2)+'\n')
  print('A138_EXACT_SOURCE_STAGE_25_MAPS_READY')
 print('A138_STAGE_PHASE',phase)
if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('--repo',type=P,required=True);p.add_argument('--stage',type=P,required=True);p.add_argument('--phase',choices=['copy','feedback','sync','tune','verify'],required=True);a=p.parse_args();main(a.repo,a.stage,a.phase)
