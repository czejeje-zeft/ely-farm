from pathlib import Path
import sys,hashlib,json,shutil,subprocess
root=Path(sys.argv[1]).resolve();stage=Path(sys.argv[2]).resolve();out=Path(sys.argv[3]).resolve();fixture=Path(__file__).resolve().parent
base='2dec8ab1d2245c1d79e648ec31b449958afd55cb'
assert stage!=root and root not in stage.parents and not stage.exists()
stage.mkdir(parents=True);out.mkdir(parents=True,exist_ok=True)
def git(*a):return subprocess.check_output(['git','-C',str(root),*a],text=True).strip()
pre=json.loads((fixture/'r5-preimages.json').read_text());rows=[]
def verify(p):
 src=root/p;assert src.is_file(),p
 blob=git('rev-parse',base+':'+p)
 assert git('hash-object',str(src))==blob,p
 bytes_=src.read_bytes();sha=hashlib.sha256(bytes_).hexdigest()
 if p in pre:assert blob==pre[p]['git_blob'] and sha==pre[p]['sha256'] and len(bytes_)==pre[p]['bytes'],p
 return src,bytes_,blob,sha
def copy(p,dest,sha=None,md5=None):
 src,b,blob,digest=verify(p)
 assert sha is None or digest==sha,p
 assert md5 is None or hashlib.md5(b).hexdigest()==md5,p
 dst=stage/dest;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(src,dst)
 assert hashlib.sha256(dst.read_bytes()).hexdigest()==digest
 rows.append({'source':p,'dest':dest,'git_blob':blob,'sha256':digest,'bytes':len(b)})
for p in pre:
 src,b,_,_=verify(p)
 if p.startswith('native/'):copy(p,Path(p).name)
for p in (fixture/'native').iterdir():
 assert p.is_file();shutil.copyfile(p,stage/p.name)
crop=json.loads((root/'assets/source-crop-a16/manifest.json').read_text())
required={'concrete-neutral.jpg','concrete_floor-nor_gl.jpg','concrete_floor-rough.jpg','concrete_floor-ao.jpg','gravel_ground_01-diffuse.jpg','gravel_ground_01-nor_gl.jpg','gravel_ground_01-rough.jpg','gravel_ground_01-ao.jpg'}
required.update(f'lettuce-alpha-{v}-{lod}.glb' for v in [0,1] for lod in ['near','mid','far'])
required.update(f'tomato-original-lod{k}.glb' for k in range(3))
by={p['file']:p for p in crop['files']}
assert len(required)==17 and required<=set(by)
for f in sorted(required):copy('assets/source-crop-a16/'+f,'assets/generated/crop-a16/'+f,sha=by[f]['sha256'])
house=json.loads((root/'assets/source-house-materials/manifest.json').read_text())['brown_planks_08']['maps']
for key in ['Diffuse','nor_gl']:
 m=house[key];f=m['file'];copy('assets/source-house-materials/brown_planks_08/'+f,'assets/generated/house-materials/brown_planks_08/'+f,sha=m['sha256'])
mud=json.loads((root/'assets/source-materials/manifest.json').read_text())['mud_forest']['maps']
for key in ['Diffuse','nor_gl']:
 m=mud[key];copy('assets/source-materials/'+m['path'],'assets/generated/terrain-scans/mud_forest/'+key.lower()+'.jpg',md5=m['md5'])
for f in ['lawn_v5_diff.jpg','lawn_v5_normal.jpg']:copy('dist/textures/'+f,'assets/generated/terrain/'+f)
assert len(rows)==31 # eight scripts/shaders + twenty-three existing asset files
receipt={'base_commit':base,'source_exact_count':len(rows),'required_crop_assets':len(required),'source_preimage_count':len(pre),'fixture_only':True,'no_full_estate_import':True,'rows':rows}
(out/'stage-receipt.json').write_text(json.dumps(receipt,indent=2)+'\n')
print('GH01_EXACT_R5_SMALL_SOURCE_STAGE_READY',len(rows))
