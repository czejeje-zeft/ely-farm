import hashlib,json,pathlib,shutil,sys,re
stage,fixture=map(pathlib.Path,sys.argv[1:3]); phase=sys.argv[3];out=pathlib.Path(sys.argv[4]);out.mkdir(parents=True,exist_ok=True)
source=stage/'assets/generated/animals-a21';alt=source/'dorper-coat-qa'
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
receipt={
'original':['0871a1b7716e340063f4990b2e06343e4f10e00f0fbb49c9d4df2d6379a79b9d','d35e9c3b9c7aca35aec4d7267b440d21e80848a95246348991a20fd958ca1edc','3728038085ef6273ecb34b5ee843cc3b89e6017a1b1766c76491d35b84cea722'],
'candidate':['eb7f6f4a289bc3d157a1a0e8754262a267481cfd0e0f9278f1e3abec674c476d','e91c37c9004d27e8bd2edbb8df3829acafe63ce9ff659f011f6ee09f8e387a42','2639b1aea1107a8808eb2838b919cb1ba6b74df085f5d624e9b1866df55974bf']}
def names():
 for i in range(3):
  stem=f'rigged-dorper-sheep-lod{i}'
  yield i,stem
def params(p):return p.read_text().split('[params]',1)[1].strip()
def destinations(p):
 text=p.read_text();s=re.search(r'(?m)^dest_files=(.*)$',text).group(1)
 return [stage/x.removeprefix('res://') for x in re.findall(r'"([^"]+)"',s)]
def invalidate(p):
 for d in destinations(p):
  assert d.parent.resolve()==(stage/'.godot/imported').resolve() and d.name.startswith('rigged-dorper-sheep-')
  d.unlink(missing_ok=True)
  # Godot-generated md5 shares basename up to platform-specific suffix.
  basename=d.name.split('.s3tc.')[0].split('.etc2.')[0].split('.ctex')[0].split('.scn')[0]
  (d.parent/(basename+'.md5')).unlink(missing_ok=True)
rows=[]
for i,stem in names():
 original=source/(stem+'.glb');candidate=fixture/'models'/(stem+'.glb')
 assert sha(original)==receipt['original'][i] and sha(candidate)==receipt['candidate'][i]
 if phase=='copy':
  alt.mkdir(exist_ok=True);shutil.copy2(candidate,alt/candidate.name)
 else:assert sha(alt/candidate.name)==receipt['candidate'][i]
 for role,ext in [('diffuse','jpg'),('normal','png'),('orm','png')]:
  if phase=='copy':continue
  a=source/(stem+'_'+role+'.'+ext+'.import');b=alt/(stem+'_'+role+'.png.import')
  assert a.is_file() and b.is_file()
  assert 'compress/mode=2' in params(a) and 'mipmaps/generate=true' in params(a),a
  if phase=='tune':
   head=b.read_text().split('[params]',1)[0]
   b.write_text(head+'[params]\n\n'+params(a)+'\n')
   invalidate(b)
  else:
   assert params(a)==params(b),(str(a),str(b))
   assert all(x.is_file() for x in destinations(a)+destinations(b)),role
  rows.append({'lod':i,'role':role,'source_raw_sha256':sha(a.with_suffix('')),'candidate_raw_sha256':sha(b.with_suffix('')),'source_params':params(a),'candidate_params':params(b),'source_sidecar_sha256':sha(a),'candidate_sidecar_sha256':sha(b),'source_dest':[(x.name,sha(x)) for x in destinations(a) if x.is_file()],'candidate_dest':[(x.name,sha(x)) for x in destinations(b) if x.is_file()]})
 if phase=='tune':
  a=source/(stem+'.glb.import');b=alt/(stem+'.glb.import')
  assert params(a)==params(b), 'GLB importer parameter divergence'
  invalidate(b)
if phase=='copy':
 for p in (fixture/'native').iterdir():
  assert not (stage/p.name).exists();shutil.copy2(p,stage/p.name)
(out/('stage-'+phase+'.json')).write_text(json.dumps({'phase':phase,'raw_glbs':receipt,'textures':rows},indent=2))
print('DORPER_STAGE_'+phase.upper()+'_PASS')
