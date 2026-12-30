"""Build-time only exact accepted R5 native terrain payload/ABI. No runtime network."""
import argparse,hashlib,json,pathlib,subprocess,sys,zipfile,shutil
P=pathlib.Path
FIXTURE=P(__file__).resolve().parent.parent/'qa/source-fixtures/a151-terrain-runtime'
SHA_RELEASE='51b78bc758f5759cbc8eaaab14e5cf4e8661717e265fdd760f5abf945f15b243'
SHA_BIND='de1d98fbe136dccf7af4377286ac41bf36a6a7e5253ff6126692e0d24c3b593d'
SHA_REF='f3e6a25fb6fc76feb56a4e90b8e0e988cd7de5cfa8cad52c5b054bf8be6e587d'
def sha(p):return hashlib.sha256(P(p).read_bytes()).hexdigest()
def main(stage,release,out):
 stage=stage.resolve();out=out.resolve();assert stage.name=="a136-native" and not out.is_relative_to(stage)
 canonical=json.loads((stage/'a136-runtime-manifest.json').read_text())
 assert len(canonical['assets'])==815 and canonical['runtime_world']=='estate_integrated_a124_farm_life_review.tscn'
 assert not (stage/'assets/terrain-a151').exists() and not (stage/'addons/terrain_3d').exists()
 ref=FIXTURE/'prior-day-source.json';accepted=FIXTURE/'accepted-binding.json'
 assert sha(ref)==SHA_REF and sha(accepted)==SHA_BIND
 for n,h in {'stage_a139_world_r1.py':'f8473942ea7f46b7c5c88e9494ceb737bcc19def503ebb17cfc90cfbb5ad4faa','stage_a139_r2.py':'730c14d71f5557fe8dc85fa17e8bd1ad7079a870af673967c057b0b0bcc790f7','bind_a139_world_candidate.py':'c4c5b327e6ccd5098fc1022cb847352d476dcfb924ce38b6ad62f1a2a572bc5f'}.items():assert sha(FIXTURE/n)==h,n
 out.mkdir(parents=True,exist_ok=False);binding=out/'binding.json'
 for script,args in [('stage_a139_world_r1.py',[]),('stage_a139_r2.py',[]),('bind_a139_world_candidate.py',['--variant','r2','--color-mode','source-dry','--output',str(binding)])]:
  subprocess.run([sys.executable,str(FIXTURE/script),'--stage',str(stage),'--world-source-receipt',str(ref),*args],check=True)
 assert sha(binding)==SHA_BIND and binding.read_bytes()==accepted.read_bytes()
 b=json.loads(binding.read_text());dst=stage/'assets/terrain-a151';dst.mkdir(parents=True)
 rows={}
 for rel,h in b['outputs'].items():
  p=stage/rel;assert sha(p)==h
  target=dst/(p.name+'.bin');shutil.copy2(p,target);assert sha(target)==h
  rows[target.relative_to(stage).as_posix()]={'bytes':target.stat().st_size,'sha256':h,'source':rel}
 for p in [ref,accepted]:
  target=dst/p.name;shutil.copy2(p,target);rows[target.relative_to(stage).as_posix()]={'bytes':target.stat().st_size,'sha256':sha(target),'source':p.name}
 for f in ['source-stage-receipt.json','a139-pilot/receipt.json','a139-pilot-r2/receipt.json']:
  shutil.copy2(stage/f,out/('pilot-r1-source-receipt.json' if f=='a139-pilot/receipt.json' else 'pilot-r2-source-receipt.json' if f=='a139-pilot-r2/receipt.json' else f))
 # Remove only disposable build-time duplicate generated map directories. Exact
 # final raw bytes live in export-compatible .bin files; no raw .png reimport.
 for p in ['a139-world-pilot','a139-pilot','a139-pilot-r2']:shutil.rmtree(stage/p)
 (stage/'source-stage-receipt.json').unlink()
 manifest=json.loads((FIXTURE/'extension-platform-manifest.json').read_text())
 assert release.stat().st_size==manifest['zip_bytes']==45665295 and sha(release)==manifest['zip_sha256']==SHA_RELEASE
 ext={}
 with zipfile.ZipFile(release) as z:
  for name,v in manifest['files'].items():
   assert z.namelist().count(name)==1;data=z.read(name)
   assert len(data)==v['bytes'] and hashlib.sha256(data).hexdigest()==v['sha256']
   p=stage/name;p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(data)
   if p.suffix=='.so':p.chmod(0o755)
   ext[name]=v
 assert len(ext)==14
 e=stage/'.godot/extension_list.cfg';e.parent.mkdir(exist_ok=True);s=e.read_text() if e.exists() else '';line='res://addons/terrain_3d/terrain.gdextension'
 if line not in s.splitlines():e.write_text(s.rstrip()+'\n'+line+'\n')
 # A136 canonical gate remains exact 815. New raw data has a separate receipt,
 # and existing *.bin/*.json/*.txt export include covers these explicitly.
 receipt={'canonical_assets_unchanged':815,'canonical_runtime_manifest_sha256':sha(stage/'a136-runtime-manifest.json'),'exact_accepted_binding_sha256':SHA_BIND,'source_reference_sha256':SHA_REF,'raw_payloads':rows,'extension_files':ext,'release_sha256':SHA_RELEASE,'source_dry_and_geometry_exact':True,'runtime_network':False,'physical_android_validation':False,'raw_total_bytes':sum(v['bytes'] for v in rows.values()),'extension_total_bytes':sum(v['bytes'] for v in ext.values())}
 (out/'a151-runtime-additions.json').write_text(json.dumps(receipt,indent=2)+'\n');shutil.copy2(out/'a151-runtime-additions.json',dst/'staging-receipt.json')
 assert sha(stage/'a136-runtime-manifest.json')==receipt['canonical_runtime_manifest_sha256']
 print('A151_EXACT_R5_OFFLINE_PLATFORM_STAGE_PASS',len(rows),len(ext),receipt['raw_total_bytes'],receipt['extension_total_bytes'])
if __name__=='__main__':
 a=argparse.ArgumentParser()
 for n in ('stage','release','out'):a.add_argument('--'+n,type=P,required=True)
 x=a.parse_args();main(x.stage,x.release,x.out)
