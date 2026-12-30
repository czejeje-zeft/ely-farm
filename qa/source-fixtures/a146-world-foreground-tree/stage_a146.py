"""Only isolated native QA staging; exact original R5 raw asset and CC0 maps."""
import argparse,hashlib,json,pathlib,shutil,subprocess,sys,re
P=pathlib.Path;R=P(__file__).parent
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
def stage(a):
 stage=a.stage.resolve();source=a.source.resolve();work=a.work.resolve();dest=stage/'assets/generated/tree-a26'
 assert stage.name=='a136-native' and (stage/'a136-runtime-manifest.json').is_file() and dest.is_dir()
 pins=json.loads((R/'exact_R5_source_asset_receipt.json').read_text())
 for name,h in {'island_tree_02-eco.glb':pins['source_glb_sha256'],**{n:v['sha256'] for n,v in pins['exact_source_images'].items()}}.items():
  assert sha(source/name)==sha(dest/name)==h,name
 subprocess.run([sys.executable,str(R/'materialize_a146.py'),'--source',str(source),'--out',str(work)],check=True)
 keys=['island_tree_02-a146-bark.glb','Diffuse-4k.jpg','nor_gl-4k.jpg','arm-4k.jpg']
 for n in keys:
  p=dest/n;assert not p.exists();shutil.copy2(work/n,p);assert sha(p)==sha(work/n)
 a.proof.write_text(json.dumps({'stage_only':True,'original_source_sha256':pins['source_glb_sha256'],'candidate_source':{n:sha(dest/n) for n in keys}},indent=2)+'\n')
 print('A146_EXACT_SOURCE_NATIVE_QA_ASSETS_STAGED',len(keys))
def tune(a):
 stage=a.stage.resolve();assert stage.name=='a136-native';dest=stage/'assets/generated/tree-a26'
 pairs={'Diffuse-4k.jpg':'a26-shared-2ca2706adc5bde6bc46f-material.jpg','nor_gl-4k.jpg':'a26-shared-3b088058cd9c8759f1ee-normal.jpg','arm-4k.jpg':'a26-shared-89e20810f61423157831-material.jpg'}
 changes={}
 def parse(text):
  head,sep,tail=text.partition('[params]\n');assert sep
  return head,dict(line.split('=',1) for line in tail.splitlines() if '=' in line)
 for n,old in pairs.items():
  orig=dest/(old+'.import');p=dest/(n+'.import');assert orig.is_file() and p.is_file()
  oh,params=parse(orig.read_text());head,existing=parse(p.read_text())
  # Retain new asset remap/dependency IDs; copy exact original material-specific
  # compression and sampler policy, override only size cap and mip generation.
  assert params['compress/mode']=='2' and params['mipmaps/generate']=='true'
  params['process/size_limit']='0';params['mipmaps/generate']='true'
  p.write_text(head+'[params]\n'+'\n'.join(k+'='+v for k,v in params.items())+'\n')
  changes[n]={'source_policy':old,'params':params,'new_import_sha256':sha(p)}
 a.proof.write_text(json.dumps({'stage_only':True,'exact_source_policy_with_4K_size_cap':changes},indent=2)+'\n')
 print('A146_QA_SOURCE_TEXTURE_POLICY_4K_MIPS_EXACT',len(changes))
if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('--stage',type=P,required=True);p.add_argument('--source',type=P);p.add_argument('--work',type=P);p.add_argument('--proof',type=P,required=True);p.add_argument('--tune-imports',action='store_true');a=p.parse_args();tune(a) if a.tune_imports else stage(a)
