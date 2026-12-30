"""Tiny pinned official extension + synthetic fixture, no estate or generated assets."""
import argparse,hashlib,json,pathlib,shutil,subprocess,zipfile
P=pathlib.Path
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def main(repo,stage,release,out):
 repo=repo.resolve();stage=stage.resolve();out=out.resolve()
 assert not stage.exists() and not out.is_relative_to(stage) and not stage.is_relative_to(repo)
 stage.mkdir(parents=True);out.mkdir(parents=True,exist_ok=True)
 fix=repo/'qa/source-fixtures/a151-terrain-render-survival'
 manifest_file=repo/'qa/source-fixtures/a151-terrain-runtime/extension-platform-manifest.json'
 assert subprocess.check_output(['git','hash-object',str(manifest_file)],text=True).strip()=='7399e5f841651a0bb7e6246f9d4a0ab12f09a528'
 manifest=json.loads(manifest_file.read_text())
 assert sha(release)==manifest['zip_sha256']=='51b78bc758f5759cbc8eaaab14e5cf4e8661717e265fdd760f5abf945f15b243'
 assert release.stat().st_size==manifest['zip_bytes']==45665295
 extension={}
 selected={'addons/terrain_3d/terrain.gdextension','addons/terrain_3d/bin/libterrain.linux.debug.x86_64.so','addons/terrain_3d/icons/terrain3d.svg','addons/terrain_3d/LICENSE.txt'}
 with zipfile.ZipFile(release) as z:
  for n in selected:
   v=manifest['files'][n];assert z.namelist().count(n)==1
   raw=z.read(n);assert len(raw)==v['bytes'] and hashlib.sha256(raw).hexdigest()==v['sha256']
   p=stage/n;p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(raw)
   if p.suffix=='.so':p.chmod(0o755)
   extension[n]=v
 assert len(extension)==4
 for n in ['fixture.gd','fixture.tscn','project.godot']:shutil.copy2(fix/n,stage/n)
 e=stage/'.godot/extension_list.cfg';e.parent.mkdir(exist_ok=True);e.write_text('res://addons/terrain_3d/terrain.gdextension\n')
 assert not (stage/'assets').exists()
 (out/'stage-proof.json').write_text(json.dumps({'official_extension':'v1.1.0-stable','zip_sha256':sha(release),'extension_files':extension,'fixture_files':{n:sha(stage/n) for n in ['fixture.gd','fixture.tscn','project.godot']},'no_estate_assets':True,'no_A151_bank':True,'no_readback':True},indent=2))
 print('T3D_MOBILE_SYNTHETIC_EXACT_STAGE_PASS')
if __name__=='__main__':
 p=argparse.ArgumentParser()
 for n in ['repo','stage','release','out']:p.add_argument('--'+n,type=P,required=True)
 a=p.parse_args();main(a.repo,a.stage,a.release,a.out)

