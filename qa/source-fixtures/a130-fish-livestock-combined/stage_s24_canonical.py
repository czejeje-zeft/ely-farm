"""Install exact S22+S23+S24 overlay into disposable R5 stage only."""
import argparse,hashlib,json,pathlib,shutil
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def desc(p):
 b=p.read_bytes();return {'git_blob':hashlib.sha1(b'blob '+str(len(b)).encode()+b'\0'+b).hexdigest(),'sha256':hashlib.sha256(b).hexdigest(),'bytes':len(b)}
def run(source,stage,fixture,receipt):
 source,stage,fixture,receipt=(pathlib.Path(x).resolve() for x in (source,stage,fixture,receipt))
 assert source.is_dir() and stage.is_dir() and source!=stage and source not in stage.parents and stage not in source.parents
 assert receipt.parent.is_dir() and not receipt.exists() and source not in receipt.parents and stage not in receipt.parents and fixture not in receipt.parents,'output must be new and outside source/stage/fixture'
 project=stage/'project.godot';rm=stage/'a136-runtime-manifest.json'
 rm_sha=sha(rm);project_sha=sha(project)
 runtime=json.loads(rm.read_text())
 assert len(runtime['assets'])==815 and runtime['startup']=='menu_integrated_a124_farm_life_review.tscn'
 assert 'run/main_scene="res://menu_integrated_a124_farm_life_review.tscn"' in project.read_text()
 assert 'assets/machinery/combine-harvester-exact-a136.scn' in runtime['assets'] and not (stage/'assets/machinery/combine-harvester-lod0.glb').exists()
 assert (stage/'assets/farm-import-attestation/combine-exact-a136.json').is_file()
 assert (stage/'assets/farm-import-attestation/combine-exact-a136-platforms.json').is_file()
 pre=json.loads((fixture/'r5-preimages.json').read_text());files=json.loads((fixture/'source-manifest.json').read_text())
 for name,row in pre.items():
  p=source/pathlib.Path(name).name;t=stage/pathlib.Path(name).name
  assert p.is_file() and desc(p)==row,'R5 source '+name
  if name=='native/project.godot':
   # Canonical prepare reads CRLF source as text and writes LF, with one
   # known test app-name replacement. All other stage bytes must match.
   raw=p.read_text(encoding='utf-8')
   assert raw.count('config/name="Ely Farm Native — Asset Lab"')==1
   assert runtime['build_identity']['application_name']=='Ely Farm A136 FarmLife Review'
   canonical=raw.replace('config/name="Ely Farm Native — Asset Lab"','config/name="Ely Farm A136 FarmLife Review (Test)"').encode('utf-8')
   assert t.read_bytes()==canonical,'canonical R5 stage project transform'
   assert desc(t)=={'git_blob':'8b4304dc3692d9a3200022236c34fec171026364','sha256':'da6182e00d4e73995016374bc69b9cfe10b03ac5d4fea92c9b88c355a5084bf7','bytes':717},'exact canonical derived project receipt'
  else:assert t.is_file() and desc(t)==row,'R5 stage '+name
 for name,row in files.items():
  p=fixture/'native'/pathlib.Path(name).name;t=stage/pathlib.Path(name).name
  assert p.is_file() and desc(p)==row,'overlay '+name
  assert (name in pre and desc(t)==pre[name]) or (name not in pre and not t.exists()),'stage target '+name
 # Copy only after verifying every immutable preimage and candidate.
 for name,row in files.items():
  t=stage/pathlib.Path(name).name;shutil.copy2(fixture/'native'/t.name,t);assert desc(t)==row
 assert sha(rm)==rm_sha and sha(project)==project_sha
 for name,row in pre.items():
  assert desc(source/pathlib.Path(name).name)==row
  if name not in files and name!='native/project.godot':assert desc(stage/pathlib.Path(name).name)==row
 r={'exact_r5_preimages':pre,'installed':files,'stage_only':True,'default_and_manifest_unchanged':True,'assets':815,'canonical_combine_preserved':True,'arrival_gate_unchanged':True,'actual_full_world_pending':True}
 pathlib.Path(receipt).write_text(json.dumps(r,indent=2)+'\n')
 print('S24_DISPOSABLE_STAGE_READY',len(files),'source files')
if __name__=='__main__':
 p=argparse.ArgumentParser()
 for x in ('source','stage','fixture','receipt'):p.add_argument('--'+x,required=True)
 a=p.parse_args();run(a.source,a.stage,a.fixture,a.receipt)
