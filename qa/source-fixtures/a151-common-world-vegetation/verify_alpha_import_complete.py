"""QA-only exact isolated source alpha import audit. Never deletes source files."""
import argparse,json,re,hashlib,pathlib,shutil,struct
P=pathlib.Path
p=argparse.ArgumentParser();p.add_argument('mode',choices=['cold','verify']);p.add_argument('--pilot',type=P,required=True);p.add_argument('--family',type=P,required=True);p.add_argument('--payload',type=P,required=True);p.add_argument('--receipt',type=P,required=True);a=p.parse_args();q=a.pilot.resolve()
assert q.name=='import-pilot' and q.is_dir() and not a.pilot.is_symlink() and not (q/'.git').exists()
family=json.loads(a.family.read_text());manifest=json.loads(a.payload.read_text());assert family['schema']=='world_light_v1' and manifest['family']=='island_tree_02'
sha=lambda b:hashlib.sha256(b).hexdigest();rows=[];names={f'{role}-{i}.png' for role in ['old','albedo'] for i in range(4)}
assert {x.name for x in q.glob('*.png')}==names and {x.name for x in q.glob('*.png.import')}=={x+'.import' for x in names}
expected={'compress/mode':'2','compress/high_quality':'false','mipmaps/generate':'true','mipmaps/limit':'-1','mipmaps/preserve_alpha_test_coverage':'false','mipmaps/alpha_test_threshold':'0.5','process/size_limit':'2048','detect_3d/compress_to':'0'}
for i in range(4):
 for role in ['old','albedo']:
  name=f'{role}-{i}.png';pin=family['source_pins'][f'island_tree_02-card-{i}.png'] if role=='old' else manifest['views'][i]['files']['reflectance'];src=q/name;side=q/(name+'.import')
  assert src.is_file() and side.is_file() and not src.is_symlink() and not side.is_symlink();b=src.read_bytes();assert len(b)==pin['bytes'] and sha(b)==pin['sha256']
  text=side.read_text();assert text.count('[params]')==1 and f'source_file="res://{name}"' in text and 'importer="texture"' in text and 'type="CompressedTexture2D"' in text
  params=text.split('[params]',1)[1];kv=dict(x.split('=',1) for x in params.splitlines() if '=' in x);assert all(kv.get(k)==v for k,v in expected.items()),name
  row={'source':name,'source_bytes':len(b),'source_sha256':sha(b),'params_sha256':sha(params.encode()),'sidecar_sha256':sha(side.read_bytes())}
  if a.mode=='verify':
   remap=[]
   for fmt in ['s3tc','etc2']:
    m=re.findall(r'^path\.'+fmt+r'="(res://\.godot/imported/'+re.escape(name)+r'-[0-9a-f]{32}\.'+fmt+r'\.ctex)"$',text,re.M);assert len(m)==1,(name,fmt)
    rel=m[0].removeprefix('res://');f=q/rel;assert f.is_file() and not f.is_symlink() and f.parent.resolve()==(q/'.godot/imported').resolve();bb=f.read_bytes();assert bb[:4]==b'GST2' and struct.unpack('<II',bb[8:16])==(1024,1024) and len(bb)>1024
    remap.append({'format':fmt,'path':m[0],'bytes':len(bb),'sha256':sha(bb),'ctex_magic':'GST2','width':1024,'height':1024})
   assert '"vram_texture": true' in text and '"imported_formats": ["s3tc_bptc", "etc2_astc"]' in text
   dest=re.findall(r'^dest_files=(\[.*\])$',text,re.M);assert len(dest)==1 and set(json.loads(dest[0]))=={x['path'] for x in remap} and len(json.loads(dest[0]))==2
   row['native_remaps']=remap
  rows.append(row)
assert len(rows)==8
if a.mode=='cold':
 cache=q/'.godot';assert cache.is_dir() and not cache.is_symlink() and cache.parent==q
 # Only the isolated generated editor/import cache. All eight .import files,
 # source PNGs, frozen .res payloads/raw12 and project are outside .godot.
 shutil.rmtree(cache);assert not cache.exists()
 for row in rows:
  assert sha((q/row['source']).read_bytes())==row['source_sha256'] and sha((q/(row['source']+'.import')).read_bytes())==row['sidecar_sha256']
 proof={'mode':'isolated_cold_cache_after_tune','source_files_exact':True,'sidecars_unchanged_by_cache_delete':True,'rows':rows}
else:
 prior=json.loads(a.receipt.read_text());assert prior['mode']=='isolated_cold_cache_after_tune' and len(prior['rows'])==8
 for old,new in zip(prior['rows'],rows):
  for k in ['source','source_bytes','source_sha256','params_sha256']:assert old[k]==new[k],(old['source'],k)
 assert len({v['path'] for x in rows for v in x['native_remaps']})==16
 proof={'mode':'all_8_dual_remap_exact_source_param_complete','source_files_exact':True,'fresh_import_params_exact':True,'remaps':16,'rows':rows,'prior_cold_receipt_sha256':sha(a.receipt.read_bytes())}
 # Native original alpha gate follows unchanged, requires all11 mips.
if a.mode=='cold':a.receipt.write_text(json.dumps(proof,indent=2)+'\n')
else:a.receipt.with_name(a.receipt.stem+'-verified.json').write_text(json.dumps(proof,indent=2)+'\n')
print('EARLY_ALPHA_IMPORT_'+a.mode.upper()+'_PASS',len(rows),'source PNGs')
