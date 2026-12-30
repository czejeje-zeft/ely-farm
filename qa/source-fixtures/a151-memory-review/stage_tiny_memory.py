"""Tiny-only exact source-bound R5 payload. Never imports or launches the estate."""
import argparse,hashlib,json,pathlib,shutil,subprocess,sys,zipfile,re
P=pathlib.Path
def sha(p):return hashlib.sha256(P(p).read_bytes()).hexdigest()
def main(repo,stage,release,out):
 repo=repo.resolve();stage=stage.resolve();out=out.resolve()
 assert stage.name=="a139-world-native-memory-tiny" and not stage.exists() and not out.is_relative_to(stage)
 fix=repo/'qa/source-fixtures/a151-terrain-runtime'
 diag=repo/'qa/source-fixtures/a151-memory-review'
 ref=fix/'prior-day-source.json';accepted=fix/'accepted-binding.json'
 assert sha(ref)=='f3e6a25fb6fc76feb56a4e90b8e0e988cd7de5cfa8cad52c5b054bf8be6e587d'
 assert sha(accepted)=='de1d98fbe136dccf7af4377286ac41bf36a6a7e5253ff6126692e0d24c3b593d'
 for n,h in {'stage_a139_world_r1.py':'f8473942ea7f46b7c5c88e9494ceb737bcc19def503ebb17cfc90cfbb5ad4faa','stage_a139_r2.py':'730c14d71f5557fe8dc85fa17e8bd1ad7079a870af673967c057b0b0bcc790f7','bind_a139_world_candidate.py':'c4c5b327e6ccd5098fc1022cb847352d476dcfb924ce38b6ad62f1a2a572bc5f'}.items():assert sha(fix/n)==h,n
 stage.mkdir(parents=True);out.mkdir(parents=True,exist_ok=True);source=json.loads(ref.read_text())
 roles={}
 for role,row in source['roles'].items():
  rel=row['path'];p=repo/'native'/rel
  assert row['kind']=='raw_file' and rel.startswith('assets/generated/') and p.is_file()
  assert sha(p)==row['raw_sha256'] and p.stat().st_size==row['bytes'],role
  target=stage/rel;target.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(p,target)
  roles[role]={'path':rel,'sha256':sha(target),'bytes':target.stat().st_size}
 assert len(roles)==17
 binding=out/'binding.json'
 for script,args in [('stage_a139_world_r1.py',[]),('stage_a139_r2.py',[]),('bind_a139_world_candidate.py',['--variant','r2','--color-mode','source-dry','--output',str(binding)])]:
  subprocess.run([sys.executable,str(fix/script),'--stage',str(stage),'--world-source-receipt',str(ref),*args],check=True)
 assert binding.read_bytes()==accepted.read_bytes()
 b=json.loads(binding.read_text());raw=stage/'assets/terrain-a151';raw.mkdir(parents=True)
 payload={}
 for rel,h in b['outputs'].items():
  source_file=stage/rel;assert sha(source_file)==h
  target=raw/(source_file.name+'.bin');shutil.copy2(source_file,target);assert sha(target)==h
  payload[target.name]={'sha256':h,'bytes':target.stat().st_size}
 assert len(payload)==9 and sum(x['bytes'] for x in payload.values())==50074560
 for source_file in [ref,accepted]:shutil.copy2(source_file,raw/source_file.name)
 # Exact released platform addon; no engine or binary substitutes.
 manifest=json.loads((fix/'extension-platform-manifest.json').read_text())
 assert release.stat().st_size==manifest['zip_bytes']==45665295 and sha(release)==manifest['zip_sha256']=='51b78bc758f5759cbc8eaaab14e5cf4e8661717e265fdd760f5abf945f15b243'
 with zipfile.ZipFile(release) as z:
  for name,v in manifest['files'].items():
   assert z.namelist().count(name)==1;data=z.read(name)
   assert len(data)==v['bytes'] and hashlib.sha256(data).hexdigest()==v['sha256']
   p=stage/name;p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(data)
   if p.suffix=='.so':p.chmod(0o755)
 assert len(manifest['files'])==14
 e=stage/'.godot/extension_list.cfg';e.parent.mkdir(exist_ok=True);e.write_text('res://addons/terrain_3d/terrain.gdextension\n')
 adapter=repo/'native/terrain_a151_r5_native_adapter.gd'
 assert sha(adapter)=='a6e53681544efd8cefa6b222abd9344ad02ab07fcdc09c4f53e67774990cebd6'
 shutil.copy2(adapter,stage/adapter.name)
 shutil.copy2(fix/'native/a151_exact_r5_wet_fixture.tscn',stage/'a151_exact_r5_wet_fixture.tscn')
 for n in ('a151_memory_owner_probe.gd','a151_exact_r5_wet_fixture.gd'):shutil.copy2(diag/'native'/n,stage/n)
 # Preserve only the exact base rendering/display options; no game autoload.
 src=(repo/'native/project.godot').read_text()
 render=re.search(r'(?ms)^\[rendering\]\s*\n(.*?)(?=^\[|\Z)',src).group(1)
 display=re.search(r'(?ms)^\[display\]\s*\n(.*?)(?=^\[|\Z)',src).group(1)
 assert 'renderer/rendering_method="gl_compatibility"' in render
 (stage/'project.godot').write_text('config_version=5\n[application]\nconfig/name="A151 R5 memory tiny diagnostic"\nconfig/features=PackedStringArray("4.8", "GL Compatibility")\n[display]\n'+display+'\n[rendering]\n'+render)
 receipt={'actual_prior_source_binding_exact':True,'tiny_fixture_not_estate':True,'role_count':len(roles),'roles':roles,'accepted_binding_sha256':sha(accepted),'payload':payload,'official_extension_sha256':sha(release),'full_estate_imported':False,'full_estate_run':False}
 (out/'tiny-stage-receipt.json').write_text(json.dumps(receipt,indent=2)+'\n')
 print("A151_MEMORY_TINY_EXACT_R5_STAGE_PASS",len(roles),len(payload))
if __name__=='__main__':
 a=argparse.ArgumentParser()
 for n in ('repo','stage','release','out'):a.add_argument('--'+n,type=P,required=True)
 x=a.parse_args();main(x.repo,x.stage,x.release,x.out)
