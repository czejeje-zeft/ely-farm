"""Optional native world diagnostic extension, exact official Terrain3D Linux only."""
import argparse,json,hashlib,pathlib,zipfile
P=pathlib.Path
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def main(stage,release,binding,reference):
 stage=stage.resolve();assert stage.name.startswith(('a136-native','a139-world-native'))
 assert (stage/'project.godot').is_file() and (stage/'a139-world-pilot').is_dir() and not (stage/'addons/terrain_3d').exists()
 b=json.loads(binding.read_text());r=json.loads(reference.read_text());assert r['actual_world'] and not r['fixture_not_world']
 assert b['world_source_receipt_sha256']==sha(reference) and b['world_source_contract_sha256']==r['contract_sha256'] and b['candidate_not_equivalent']
 for rel,h in b['outputs'].items():
  x=(stage/rel).resolve();assert x.is_relative_to(stage/'a139-world-pilot') and sha(x)==h
 m=json.loads(P(__file__).with_name('extension-manifest.json').read_text())
 assert release.stat().st_size==m['zip_bytes']==45665295 and sha(release)==m['zip_sha256']=='51b78bc758f5759cbc8eaaab14e5cf4e8661717e265fdd760f5abf945f15b243'
 allowed={'addons/terrain_3d/LICENSE.txt','addons/terrain_3d/bin/libterrain.linux.debug.x86_64.so','addons/terrain_3d/bin/libterrain.linux.release.x86_64.so','addons/terrain_3d/extras/shaders/minimum.gdshader','addons/terrain_3d/icons/terrain3d.svg','addons/terrain_3d/terrain.gdextension'}
 assert set(m['files'])==allowed
 data={}
 with zipfile.ZipFile(release) as z:
  for rel in allowed:
   assert z.namelist().count(rel)==1;v=z.read(rel)
   assert len(v)==m['files'][rel]['bytes'] and hashlib.sha256(v).hexdigest()==m['files'][rel]['sha256']
   data[rel]=v
 for rel,v in data.items():
  dst=stage/rel;dst.parent.mkdir(parents=True,exist_ok=True);dst.write_bytes(v)
  if dst.suffix=='.so':dst.chmod(0o755)
 ext=stage/'.godot/extension_list.cfg';ext.parent.mkdir(parents=True,exist_ok=True)
 content=ext.read_text() if ext.is_file() else '';entry='res://addons/terrain_3d/terrain.gdextension'
 if entry not in content.splitlines():ext.write_text(content.rstrip()+'\n'+entry+'\n')
 print('A139_WORLD_OFFICIAL_LINUX_EXTENSION_STAGE_EXACT',len(data),m['zip_sha256'])
if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('--stage',type=P,required=True);p.add_argument('--release',type=P,required=True);p.add_argument('--binding',type=P,required=True);p.add_argument('--world-source-receipt',type=P,required=True);a=p.parse_args();main(a.stage,a.release,a.binding,a.world_source_receipt)
