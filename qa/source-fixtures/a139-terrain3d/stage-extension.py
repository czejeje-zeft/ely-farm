"""Extract exact official Terrain3D Linux extension into an isolated CI stage only."""
import argparse,hashlib,json,pathlib,zipfile
ROOT=pathlib.Path(__file__).resolve().parent
def sha(x):return hashlib.sha256(x).hexdigest()
def main(stage,release):
 stage=stage.resolve();release=release.resolve()
 assert stage.name=='a138-tiny-native' and (stage/'source-stage-receipt.json').is_file() and (stage/'project.godot').is_file()
 assert not (stage/'addons/terrain_3d').exists()
 receipt=json.loads((stage/'source-stage-receipt.json').read_text())
 assert receipt['actual_imported_runtime_parity_required'] is True and len(receipt['source_stage'])==28
 ref=stage/'r4-packing-source-receipt.json'
 assert sha(ref.read_bytes())=='6a77d0ab434b4a0f124eb0a134f18e3e74d9520276123e85e356a17f79e08dc1'
 exact=json.loads(ref.read_text())['evidence'][0]['actual']
 assert exact['count']==27
 texture_paths={x['image']['path'].removeprefix('res://') for x in exact['textures'] if x['image']['path']}
 expected=texture_paths|{'assets/landscape-a125/lawn_a125_normal_rough_ao.bin','estate_a125r2_lawn_pbr_candidate.gdshader','estate_terrain_a74.gdshader'}
 assert len(texture_paths)==25 and set(receipt['source_stage'])==expected
 for rel,row in receipt['source_stage'].items():
  x=(stage/rel).resolve();assert x.is_relative_to(stage) and x.is_file(),rel
  assert x.stat().st_size==row['bytes'] and sha(x.read_bytes())==row['raw_sha256'],rel
 m=json.loads((ROOT/'extension-manifest.json').read_text())
 assert release.stat().st_size==m['zip_bytes']==45665295 and sha(release.read_bytes())==m['zip_sha256']=='51b78bc758f5759cbc8eaaab14e5cf4e8661717e265fdd760f5abf945f15b243'
 paths=set(m['files'])
 assert paths=={'addons/terrain_3d/LICENSE.txt','addons/terrain_3d/bin/libterrain.linux.debug.x86_64.so','addons/terrain_3d/bin/libterrain.linux.release.x86_64.so','addons/terrain_3d/extras/shaders/minimum.gdshader','addons/terrain_3d/icons/terrain3d.svg','addons/terrain_3d/terrain.gdextension'}
 data={}
 with zipfile.ZipFile(release) as archive:
  for p in paths:
   assert archive.namelist().count(p)==1
   x=archive.read(p);assert len(x)==m['files'][p]['bytes'] and sha(x)==m['files'][p]['sha256'],p;data[p]=x
 for p,x in data.items():
  dst=(stage/p).resolve();assert dst.is_relative_to(stage)
  dst.parent.mkdir(parents=True,exist_ok=True);dst.write_bytes(x)
  if dst.suffix=='.so':dst.chmod(0o755)
  assert sha(dst.read_bytes())==m['files'][p]['sha256']
 ext=stage/'.godot/extension_list.cfg';ext.parent.mkdir(parents=True,exist_ok=True)
 content=ext.read_text() if ext.is_file() else ''
 entry='res://addons/terrain_3d/terrain.gdextension'
 if entry not in content.splitlines():ext.write_text(content.rstrip()+'\n'+entry+'\n')
 assert entry in ext.read_text().splitlines()
 print('A139_OFFICIAL_LINUX_EXTENSION_STAGE_EXACT',len(data),m['zip_sha256'])
if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('--stage',type=pathlib.Path,required=True);p.add_argument('--release',type=pathlib.Path,required=True);a=p.parse_args();main(a.stage,a.release)
