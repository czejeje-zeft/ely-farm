"""Deterministic staged vehicle-only GLB external image dedup; no source edits."""
import argparse,collections,copy,hashlib,json,pathlib,re,shutil,struct
from urllib.parse import quote
def sha(b):return hashlib.sha256(b).hexdigest()
def parse_glb(path):
 b=path.read_bytes();magic,version,total=struct.unpack_from('<4sII',b)
 assert magic==b'glTF' and version==2 and total==len(b),path
 n,tag=struct.unpack_from('<II',b,12);assert tag==0x4e4f534a
 j=json.loads(b[20:20+n]);bn,tag=struct.unpack_from('<II',b,20+n);assert tag==0x004e4942 and 28+n+bn==len(b)
 return j,b[28+n:]
def emit_glb(j,bin):
 s=json.dumps(j,separators=(',',':'),ensure_ascii=False).encode();s+=b' '*((-len(s))%4)
 bin+=b'\0'*((-len(bin))%4)
 return struct.pack('<4sII',b'glTF',2,12+8+len(s)+8+len(bin))+struct.pack('<II',len(s),0x4e4f534a)+s+struct.pack('<II',len(bin),0x004e4942)+bin
def view_bytes(j,bin,i):
 v=j['bufferViews'][i];assert v.get('buffer',0)==0
 at=v.get('byteOffset',0);return bin[at:at+v['byteLength']]
def roles_for(j):
 roles=collections.defaultdict(set)
 def walk(o,key=''):
  if isinstance(o,dict):
   if key.endswith('Texture') and isinstance(o.get('index'),int):
    role='normal' if 'normal' in key.lower() else 'color' if key in ('baseColorTexture','emissiveTexture','diffuseTexture','specularColorTexture','sheenColorTexture') else 'linear'
    t=j['textures'][o['index']]
    assert 'source' in t and not t.get('extensions')
    roles[t['source']].add(role)
   for k,v in o.items():walk(v,k)
  elif isinstance(o,list):
   for v in o:walk(v,key)
 walk(j['materials'])
 return roles
def known_view_refs(j):
 out=set()
 def walk(o):
  if isinstance(o,dict):
   for k,v in o.items():
    if k=='bufferView':assert isinstance(v,int);out.add(v)
    else:walk(v)
  elif isinstance(o,list):
   for v in o:walk(v)
 jj=copy.deepcopy(j);jj.pop('images',None);walk(jj)
 return out
def stage(src,dest):
 assert dest.resolve()!=src.resolve() and not dest.exists(), "fresh isolated staging root only"
 src=src.resolve();dest=dest.resolve()
 source_base=src/'assets/generated'
 glbs=sorted((source_base/'vehicles-a38').glob('*.glb'))+sorted((source_base/'vehicle-lod-a51').glob('*.glb'))
 assert len(glbs)==18
 baseline=dest/'baseline';candidate=dest/'candidate';baseline.mkdir(parents=True);candidate.mkdir()
 canonical=pathlib.Path('assets/generated/vehicle-texture-canonical-a127')
 groups={};records=[];total_before=0;total_after=0
 for p in glbs:
  rel=p.relative_to(src);j,bin=parse_glb(p)
  assert len(j['buffers'])==1 and not j['buffers'][0].get('uri')
  assert all(not v.get('extensions') for v in j['bufferViews']), "unsupported compressed view extension"
  roles=roles_for(j);q=copy.deepcopy(j);image_views={im['bufferView'] for im in j['images']};assert not(image_views&known_view_refs(j))
  (baseline/rel).parent.mkdir(parents=True,exist_ok=True);(candidate/rel).parent.mkdir(parents=True,exist_ok=True)
  shutil.copy2(p,baseline/rel);shutil.copy2(pathlib.Path(str(p)+'.import'),pathlib.Path(str(baseline/rel)+'.import'))
  shutil.copy2(pathlib.Path(str(p)+'.import'),pathlib.Path(str(candidate/rel)+'.import'))
  rec={'source':str(rel),'original_sha256':sha(p.read_bytes()),'before_bytes':p.stat().st_size,'images':[],'non_image_views':[]}
  for i,im in enumerate(j['images']):
   assert 'bufferView' in im and 'uri' not in im
   raw=view_bytes(j,bin,im['bufferView']);h=sha(raw);r='+'.join(sorted(roles[i])) or 'unused'
   suffix={'image/jpeg':'.jpg','image/png':'.png'}[im['mimeType']]
   old=p.parent/(p.stem+'_'+im['name']+suffix);assert old.read_bytes()==raw,(p,im)
   cfg=pathlib.Path(str(old)+'.import').read_text();params=cfg.split('[params]',1)[1].strip()
   ph=sha(params.encode());key=(h,r,ph)
   old_dest=re.search(r'^path="res://(.+?)"',cfg,re.M).group(1)
   old_ctex=(src/old_dest).read_bytes()
   cname=canonical/(r+'-'+h+'-'+ph[:12]+suffix)
   if key not in groups:
    target=candidate/cname;target.parent.mkdir(parents=True,exist_ok=True);target.write_bytes(raw)
    rpath='res://'+cname.as_posix();ctex='res://.godot/imported/'+target.name+'-'+hashlib.md5(rpath.encode()).hexdigest()+'.ctex'
    importcfg=f'[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\npath="{ctex}"\nmetadata={{\n"vram_texture": false\n}}\n\n[deps]\n\nsource_file="{rpath}"\ndest_files=["{ctex}"]\n\n[params]\n\n'+params+'\n'
    pathlib.Path(str(target)+'.import').write_text(importcfg)
    groups[key]={'uri':str(cname),'encoded_sha256':h,'usage_role':r,'import_params_sha256':ph,'baseline_ctex_sha256':sha(old_ctex),'baseline_ctex_bytes':len(old_ctex),'encoded_bytes':len(raw),'uses':0}
   g=groups[key];assert g['baseline_ctex_sha256']==sha(old_ctex) and g['uri']==str(cname)
   g['uses']+=1
   # Path relative to the GLB's sibling source folders, no external network URI.
   assert rel.parent.parent==canonical.parent
   q['images'][i].pop('bufferView');q['images'][i]['uri']='../'+canonical.name+'/'+cname.name
   rec['images'].append({'index':i,'name':im['name'],'encoded_sha256':h,'role':r,'canonical':str(cname),'baseline_extracted_path':str(old.relative_to(src)),'baseline_ctex_sha256':sha(old_ctex)})
  # Preserve every bufferView index and all non-image bytes. Replace each
  # now-unreferenced image view by a four-byte inert placeholder; only offsets change.
  newbin=bytearray()
  for i,v in enumerate(j['bufferViews']):
   newbin.extend(b'\0'*((-len(newbin))%4));q['bufferViews'][i]['byteOffset']=len(newbin)
   if i in image_views:
    assert not v.get('target') and not v.get('byteStride')
    newbin.extend(b'\0'*4);q['bufferViews'][i]['byteLength']=4
   else:
    raw=view_bytes(j,bin,i);newbin.extend(raw);rec['non_image_views'].append({'index':i,'bytes':len(raw),'sha256':sha(raw)})
  q['buffers'][0]['byteLength']=len(newbin)
  cp=candidate/rel;cp.write_bytes(emit_glb(q,bytes(newbin)))
  out,ob=parse_glb(cp)
  for v in rec['non_image_views']:assert sha(view_bytes(out,ob,v['index']))==v['sha256']
  # Exact all original semantics apart from image URI, removed unused image
  # views, buffer sizes/offsets. Verify especially nodes/skin/animations.
  for k in j:
   if k not in ('images','bufferViews','buffers'):assert j[k]==out[k],(p,k)
  for i,v in enumerate(j['bufferViews']):
   if i not in image_views:
    assert {k:x for k,x in v.items() if k!='byteOffset'}=={k:x for k,x in out['bufferViews'][i].items() if k!='byteOffset'}
  rec['candidate_sha256']=sha(cp.read_bytes());rec['after_bytes']=cp.stat().st_size;rec['source_semantics_exact']=True
  records.append(rec);total_before+=p.stat().st_size;total_after+=cp.stat().st_size
 manifest={'files':records,'canonical_groups':list(groups.values()),'stats':{'glbs':len(records),'image_references':sum(g['uses'] for g in groups.values()),'canonical_images':len(groups),'original_glb_bytes':total_before,'candidate_glb_bytes':total_after,'canonical_image_bytes':sum(g['encoded_bytes'] for g in groups.values()),'baseline_ctex_total':sum(g['baseline_ctex_bytes']*g['uses'] for g in groups.values()),'expected_canonical_ctex_total':sum(g['baseline_ctex_bytes'] for g in groups.values()),'non_image_buffer_views_exact':sum(len(r['non_image_views']) for r in records)}}
 (dest/'manifest.json').write_text(json.dumps(manifest,indent=2))
 print(json.dumps(manifest['stats'],indent=2))
if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('source',type=pathlib.Path);p.add_argument('stage',type=pathlib.Path);a=p.parse_args();stage(a.source,a.stage)
