"""Opt-in source-only R5 private local reflection QA stage. Never writes checkout/default."""
import argparse,pathlib,json,hashlib,subprocess,shutil
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def blob(p):return subprocess.check_output(['git','hash-object',str(p)],text=True).strip()
def run(source,stage,fixture,out):
 source,stage,fixture,out=map(lambda x:pathlib.Path(x).resolve(),(source,stage,fixture,out))
 assert source.is_dir() and stage.is_dir() and source!=stage and source not in stage.parents and stage not in source.parents
 assert out.is_dir() and not (out/'stage-receipt.json').exists() and source not in out.parents and stage not in out.parents and fixture not in out.parents
 project=stage/'project.godot';manifest=stage/'a136-runtime-manifest.json';ma=sha(manifest);pr=sha(project)
 runtime=json.loads(manifest.read_text());assert len(runtime['assets'])==815 and runtime['startup']=='menu_integrated_a124_farm_life_review.tscn'
 assert pr=='da6182e00d4e73995016374bc69b9cfe10b03ac5d4fea92c9b88c355a5084bf7' and blob(project)=='8b4304dc3692d9a3200022236c34fec171026364'
 assert blob(source/'project.godot')=='2e2c97bf6fcf52d08741984131226ab56d7aa0fb'
 assert 'assets/machinery/combine-harvester-exact-a136.scn' in runtime['assets'] and not (stage/'assets/machinery/combine-harvester-lod0.glb').exists()
 assert (stage/'assets/farm-import-attestation/combine-exact-a136.json').is_file() and (stage/'assets/farm-import-attestation/combine-exact-a136-platforms.json').is_file()
 pre=json.loads((fixture/'r5-preimages.json').read_text())
 for name,h in pre.items():assert blob(source/name)==h and blob(stage/name)==h,'exact source/stage '+name
 maps={'clean-plaster.jpg':'7bfe44a16998d75b264048b0028a8c160b6e1239140003e9040a7135e5365f00','nor_gl.jpg':'eb572ca3630d5bfde72e2601b1f02412da23ca005cd19384dced8690be4cb783','rough.jpg':'4ff1fe957cd161b07f721fe6c28a9459c8c2e8ec65627a26c16e483a07c80d85'}
 for name,h in maps.items():assert sha(stage/'assets/generated/house-a15/materials/white_plaster_02'/name)==h,'exact original source photo map '+name
 sky_raw={
  'sky-a54/kloppenheim_03_puresky.hdr':'f906a7334e5d57007fa5516bd141df2ada8fdc3d2ba0c8bdf445d64f1bbb010a',
  'sky-a54/overcast_soil_puresky.hdr':'5414e1ac0c35e451d28595b2a2cba05e2ca301fdeb755b0a469408443093dafc',
  'sky-a121r2/qwantani_noon_diffuse_repaired.hdr':'83823110b04bd1b5c201400bd84a20cd0b77cb9964ffc72c83be40215b3b6009',
  'sky-a121r2/kloofendal_48d_partly_cloudy_puresky.hdr':'5244534e9cf5b606f2ff513aa00ddb161b0a4826ffd88a0d3bd03ac29247d198'}
 for name,h in sky_raw.items():assert sha(stage/'assets/generated'/name)==h,'exact authorized R5 live sky '+name
 files=json.loads((fixture/'source-manifest.json').read_text())
 for name,row in files.items():
  p=fixture/'native'/name;assert sha(p)==row['sha256'] and p.stat().st_size==row['bytes'] and not (stage/name).exists()
 for name,row in files.items():
  shutil.copy2(fixture/'native'/name,stage/name);assert sha(stage/name)==row['sha256']
 assert sha(manifest)==ma and sha(project)==pr
 for name,h in pre.items():assert blob(source/name)==h and blob(stage/name)==h
 rec={'stage_only':True,'source_and_default_manifest_unchanged':True,'assets':815,'r5_exact_blobs':pre,'staged_source_plaster_photo_hashes':maps,'staged_existing_sky_photo_hashes':sky_raw,'new_qa_files':files,'actual_native_visual_pending':True}
 (out/'stage-receipt.json').write_text(json.dumps(rec,indent=2)+'\n');print('S29_DISPOSABLE_STAGE_READY',len(files),'QA-only files')
if __name__=='__main__':
 p=argparse.ArgumentParser()
 for x in ('source','stage','fixture','out'):p.add_argument('--'+x,required=True)
 a=p.parse_args();run(a.source,a.stage,a.fixture,a.out)
