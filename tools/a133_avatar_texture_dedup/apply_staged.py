"""Apply only the proven A133 avatar derivative to a fresh lean export stage.

Requires the exact source receipt and explicit original/native vs stage paths.
No original asset/manifest writes. Run after lean stage copying, BEFORE Godot
first import. Only the copied stage manifest is amended.
"""
import argparse,copy,hashlib,json,os,pathlib,re,tempfile,struct
from dedup import parse_glb,emit_glb,view_bytes,roles_for,known_view_refs,sha

def generic_params(s):
 s=re.sub(r'(?m)^process/size_limit=\d+', 'process/size_limit=2048',s)
 s=re.sub(r'(?m)^compress/mode=\d+', 'compress/mode=2',s)
 s=re.sub(r'(?m)^compress/high_quality=.*$', 'compress/high_quality=false',s)
 s=re.sub(r'(?m)^detect_3d/compress_to=\d+', 'detect_3d/compress_to=0',s)
 s=re.sub(r'(?m)^mipmaps/generate=.*$', 'mipmaps/generate=true',s)
 return s.strip()
def verified_path(root,rel):
 p=(root/rel).resolve()
 assert p.is_relative_to(root),rel
 return p
def manifest_for_stage(stage):
 candidates=list(stage.glob('a*-runtime-manifest.json'))
 assert len(candidates)==1 and re.fullmatch(r'a\d+-runtime-manifest.json',candidates[0].name)
 tag=candidates[0].name.split('-')[0]
 assert stage.name.startswith(tag+'-native') and (stage/'project.godot').is_file()
 return candidates[0]
def apply(source,stage,expected,params,receipt_path):
 source=source.resolve();stage=stage.resolve();receipt_path=receipt_path.resolve()
 assert source!=stage and not source.is_relative_to(stage) and not stage.is_relative_to(source)
 assert source.is_dir() and stage.is_dir() and not (stage/'.godot').exists(), 'Must run before first import'
 assert not receipt_path.is_relative_to(source) and not receipt_path.is_relative_to(stage)
 manifest_path=manifest_for_stage(stage);manifest=json.loads(manifest_path.read_text());assets=set(manifest['assets'])
 assert len(expected['files'])==3 and len(expected['canonical_groups'])==10
 assert expected['stats']['image_references']==25
 expected_groups={g['uri']:g for g in expected['canonical_groups']}
 params=params.strip()
 ps=sha(params.encode());assert {g['import_params_sha256'] for g in expected_groups.values()}=={ps}
 orig_paths={r['source'] for r in expected['files']}
 old_images={im['baseline_extracted_path']:im for r in expected['files'] for im in r['images']}
 assert len(old_images)==25 and orig_paths<=assets and set(old_images)<=assets
 # Reject all actual staged dependency-bearing formats. Only the authoritative
 # stage manifest and exact old image remaps scheduled for deletion may contain
 # intentional old paths. Check old UID aliases as well as names.
 basenames={pathlib.Path(n).name for n in old_images}
 old_remaps={rel+'.import' for rel in old_images}
 old_uids=set()
 for rel in old_images:
  for base in (source,stage):
   meta=verified_path(base,rel+'.import');assert meta.is_file(),('Missing old texture import metadata for UID audit',rel)
   cfg=meta.read_text(encoding='utf-8')
   u=re.search(r'(?m)^uid="(uid://[^"]+)"',cfg)
   assert u,('Missing old texture UID',rel)
   old_uids.add(u[1])
 pattern=re.compile('|'.join(re.escape(n) for n in sorted(basenames|old_uids,key=len,reverse=True)),re.IGNORECASE)
 text_suffix={'.gd','.gdshader','.tscn','.tres','.cfg','.json','.txt','.godot','.gltf','.import','.uid','.gdextension','.ini','.csv','.md','.xml'}
 known_nonreferencing_binary={'.jpg','.jpeg','.png','.webp','.hdr','.bin','.le18','.wav','.ogg','.mp3'}
 # Exact A128 road binary was inspected by actual Godot ResourceLoader:
 # no external dependencies, true tracked blob SHA3344c22f..., source byte
 # SHA below. Unknown binary scenes are not waved through.
 exact_binary_no_deps={'assets/roads-a128/canonical-road.scn':'f7c5cc587bf61f56e66f40731cb2927b35a023864e9cee92f2b6534261cebb91'}
 scan_receipt={'text_files':0,'glb_json_headers':0,'known_binary_files':0,'exact_binary_no_dependencies':{},'old_self_remaps_to_delete':len(old_remaps),'old_texture_uid_aliases':len(old_uids)}
 for p in stage.rglob('*'):
  if not p.is_file() or p==manifest_path:continue
  rel=p.relative_to(stage).as_posix()
  if rel in old_remaps:continue
  suffix=p.suffix.lower()
  if suffix in text_suffix:
   try:txt=p.read_text(encoding='utf-8')
   except UnicodeDecodeError:raise ValueError(f'Unexpected binary text: {rel}')
   scan_receipt['text_files']+=1
  elif suffix=='.glb':
   with p.open('rb') as f:
    h=f.read(20);assert len(h)==20,rel
    magic,version,total,n,typ=struct.unpack('<4sIIII',h)
    assert magic==b'glTF' and version==2 and total==p.stat().st_size and typ==0x4e4f534a and 0<n<=total-20,rel
    raw=f.read(n);assert len(raw)==n,rel
   txt=raw.decode('utf-8');json.loads(txt)
   scan_receipt['glb_json_headers']+=1
  elif suffix in ('.scn','.res'):
   assert rel in exact_binary_no_deps and sha(p.read_bytes())==exact_binary_no_deps[rel],('Unverified binary scene dependencies',rel)
   scan_receipt['exact_binary_no_dependencies'][rel]=exact_binary_no_deps[rel]
   continue
  elif suffix in known_nonreferencing_binary:
   scan_receipt['known_binary_files']+=1;continue
  else:raise ValueError('Unverified staged file format: '+rel)
  hit=pattern.search(txt)
  if hit:raise ValueError('Direct old avatar texture reference: '+rel+' '+hit.group(0))
 # Verify every old copied asset and source bytes before generating or removing any.
 for rel,im in old_images.items():
  p=verified_path(stage,rel);s=verified_path(source,rel)
  assert p.is_file() and sha(p.read_bytes())==im['encoded_sha256']
  assert s.is_file() and sha(s.read_bytes())==im['encoded_sha256']
  meta=pathlib.Path(str(p)+'.import')
  if meta.is_file():
   cfg=meta.read_text()
   assert 'importer="texture"' in cfg and generic_params(cfg.split('[params]',1)[1])==generic_params(params),rel
 for r in expected['files']:
  assert sha(verified_path(stage,r['source']).read_bytes())==r['original_sha256']
  assert sha(verified_path(source,r['source']).read_bytes())==r['original_sha256']
 canonical_dir=stage/'assets/avatar-texture-canonical-a133'
 assert not canonical_dir.exists()
 # Build all output in temporary sibling inside stage; no changes before exact
 # expected transformed SHA and all canonical source bytes pass.
 with tempfile.TemporaryDirectory(prefix='.avatar-a133-stage-',dir=stage) as td:
  tmp=pathlib.Path(td);generated={};result={}
  for r in expected['files']:
   p=verified_path(stage,r['source']);j,bin=parse_glb(p);q=copy.deepcopy(j)
   views={im['bufferView'] for im in j['images']};assert not views&known_view_refs(j)
   roles=roles_for(j)
   for e in r['images']:
    i=e['index'];im=j['images'][i];raw=view_bytes(j,bin,im['bufferView'])
    role='+'.join(sorted(roles[i])) or 'unused'
    assert sha(raw)==e['encoded_sha256'] and role==e['role']
    g=expected_groups[e['canonical']]
    assert g['encoded_sha256']==e['encoded_sha256'] and g['usage_role']==role
    canonical=pathlib.Path(e['canonical']);target=tmp/canonical
    if e['canonical'] not in generated:
     target.parent.mkdir(parents=True,exist_ok=True);target.write_bytes(raw)
     rpath='res://'+canonical.as_posix();ctex='res://.godot/imported/'+target.name+'-'+hashlib.md5(rpath.encode()).hexdigest()+'.ctex'
     cfg=f'[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\npath="{ctex}"\nmetadata={{\n"vram_texture": false\n}}\n\n[deps]\n\nsource_file="{rpath}"\ndest_files=["{ctex}"]\n\n[params]\n\n'+params+'\n'
     pathlib.Path(str(target)+'.import').write_text(cfg);generated[e['canonical']]=sha(raw)
    q['images'][i].pop('bufferView');q['images'][i]['uri']='../'+canonical.parent.name+'/'+canonical.name
   newbin=bytearray()
   for i,v in enumerate(j['bufferViews']):
    newbin.extend(b'\0'*((-len(newbin))%4));q['bufferViews'][i]['byteOffset']=len(newbin)
    if i in views:newbin.extend(b'\0'*4);q['bufferViews'][i]['byteLength']=4
    else:newbin.extend(view_bytes(j,bin,i))
   q['buffers'][0]['byteLength']=len(newbin);output=emit_glb(q,bytes(newbin))
   assert sha(output)==r['candidate_sha256'],r['source']
   dest=tmp/r['source'];dest.parent.mkdir(parents=True,exist_ok=True);dest.write_bytes(output)
   result[r['source']]=sha(output)
  assert generated=={u:g['encoded_sha256'] for u,g in expected_groups.items()}
  assert len(result)==3
  # Only after all proofs pass, copy canonical folder and atomically replace
  # Three copied GLBs. On any external I/O failure discard this fresh stage.
  os.replace(tmp/'assets/avatar-texture-canonical-a133',canonical_dir)
  for rel in result:os.replace(tmp/rel,verified_path(stage,rel))
  for rel in old_images:
   p=verified_path(stage,rel);p.unlink()
   meta=pathlib.Path(str(p)+'.import')
   if meta.exists():meta.unlink()
  manifest['assets']=sorted((assets-set(old_images))|set(generated))
  manifest['a133_avatar_texture_derivative']={'source_glbs':3,'old_copied_images':25,'canonical_images':10,'original_glb_sha':{r['source']:r['original_sha256'] for r in expected['files']},'exact_glb_sha':result,'canonical_image_sha':generated}
  manifest_path.write_text(json.dumps(manifest),encoding='utf-8')
 # Source files untouched (after mutation, validate original SHA again).
 for r in expected['files']:assert sha(verified_path(source,r['source']).read_bytes())==r['original_sha256']
 for rel,im in old_images.items():assert sha(verified_path(source,rel).read_bytes())==im['encoded_sha256']
 receipt={'applied_staged_derivative_only':True,'original_source_files_verified_unchanged':28,'original_stage_manifest_assets':len(assets),'new_stage_manifest_assets':len(manifest['assets']),'removed_copied_image_paths':25,'created_canonical_image_paths':10,'candidate_glbs_exact':result,'canonical_images_exact':generated,'direct_old_reference_scan_passed':True,'dependency_scan':scan_receipt,'source_provenance_manifests_retained':True}
 receipt_path.parent.mkdir(parents=True,exist_ok=True);receipt_path.write_text(json.dumps(receipt,indent=2))
 print("A133_STAGED_DERIVATIVE_EXACT_PASS",len(result),len(generated),len(old_images))
if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('--source',required=True,type=pathlib.Path);p.add_argument('--stage',required=True,type=pathlib.Path);p.add_argument('--expected',required=True,type=pathlib.Path);p.add_argument('--params',required=True,type=pathlib.Path);p.add_argument('--receipt',required=True,type=pathlib.Path);a=p.parse_args()
 apply(a.source,a.stage,json.loads(a.expected.read_text()),a.params.read_text(),a.receipt)
