"""Validate exact original source/stage and copy only the three QA additions."""
import hashlib,json,pathlib as P,subprocess,shutil,sys
root=P.Path(__file__).resolve().parent
source,stage,out=map(lambda v:P.Path(v).resolve(),sys.argv[1:])
assert source.is_dir() and stage.is_dir() and source!=stage and source not in stage.parents and stage not in source.parents
assert stage!=out and stage not in out.parents and source not in out.parents
assert not (out/'proof.json').exists() and not (out/'stage-receipt.json').exists()
out.mkdir(parents=True,exist_ok=True)
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def literal_normalized_sha(data,new,old):
 token=new.encode('ascii')
 assert data.count(token)==1,('expected exactly one live SHA occurrence',new)
 return hashlib.sha256(data.replace(token,old.encode('ascii'),1)).hexdigest()

head=subprocess.check_output(['git','-C',str(source),'rev-parse','HEAD'],text=True).strip()
if head not in ('2dec8ab1d2245c1d79e648ec31b449958afd55cb','caea63df72ff3ea9d209fa47c5d3415c21d728e6'):
 parent=subprocess.check_output(['git','-C',str(source),'rev-parse','HEAD^'],text=True).strip()
 assert parent=='caea63df72ff3ea9d209fa47c5d3415c21d728e6',('direct S32 parent required',head,parent)
 changes=subprocess.check_output(['git','-C',str(source),'diff','--name-status','HEAD^','HEAD'],text=True).splitlines()
 paths=[".github/workflows/native-s37r2-hall-actual.yml","qa/source-fixtures/s37-hall-actual/README.md","qa/source-fixtures/s37-hall-actual/canonical-pre-s32.json","qa/source-fixtures/s37-hall-actual/native/qa_hall_s37.gd","qa/source-fixtures/s37-hall-actual/native/qa_hall_s37.tscn","qa/source-fixtures/s37-hall-actual/native/qa_parse_guard_s37.gd","qa/source-fixtures/s37-hall-actual/native_watchdog_s37.py","qa/source-fixtures/s37-hall-actual/run_s37.sh","qa/source-fixtures/s37-hall-actual/source-manifest.json","qa/source-fixtures/s37-hall-actual/stage_s37.py","qa/source-fixtures/s37-hall-actual/verify_actual_s37.py"]
 assert sorted(changes)==sorted('A\t'+p for p in paths),changes
runtime=json.loads((stage/'a136-runtime-manifest.json').read_text())
names=set(runtime['assets'])|set(runtime['data'])|set(runtime['scripts'])|set(runtime['scenes'])|set(runtime['shaders'])|{'a136-runtime-manifest.json','project.godot'}
assert len(runtime['assets'])==815 and runtime['startup']=='menu_integrated_a124_farm_life_review.tscn' and len(names)==1347
expected=json.loads((root/'canonical-pre-s32.json').read_text())
assert set(expected)==names
# R1 failed before native: exactly a generated Godot PackedScene and two
# text attestations varied across runs. No broad exceptions, no renderer or
# residence edits. All current 1,347 bytes are still frozen before/after.
SCN='assets/machinery/combine-harvester-exact-a136.scn'
REC='assets/farm-import-attestation/combine-exact-a136.json'
PLAT='assets/farm-import-attestation/combine-exact-a136-platforms.json'
MAN='a136-runtime-manifest.json'
RAW='assets/machinery/combine-harvester-lod0.glb'
OLD='8fa49954eb15cef3f15e4cabee2a386e69df88c97aa8867dba6009f0dfd3921d'
RAW_SHA='7fb5e84f802dddf2f7b4917384b2857a4fb531c80cfbe0e8ed112c997d043515'
FINGERPRINT='9f6e187144cd219942fec9c82715b04651c932856e4ff801c1f1c837b33b26a7'
RELOAD_SHA='7ad4f1ad280a5ed17c8523adeb74ba2cfc668bd732a74fb3c3dca87af95c81ee'
BAKE_LOG_SHA='c791f176eab9a57d3cf98cabf3f65895cceba7174c2c6b8b95609bec9bac876c'
PLATFORM_SHA='31946c158706d7d4e591105491023a8399965d565bd867467feb995d1c103f58'
exceptions={SCN,REC,MAN}
assert expected[SCN]==OLD and expected[PLAT]==PLATFORM_SHA and len(names-exceptions)==1344
assert all((stage/n).is_file() for n in names)
actual={n:sha(stage/n) for n in sorted(names)}
different={n for n in names if actual[n]!=expected[n]}
assert different in (set(),exceptions),('unexpected canonical differences',sorted(different))
assert all(actual[n]==expected[n] for n in names-exceptions)
record=json.loads((stage/REC).read_text())
new=actual[SCN]
assert len(new)==64 and record['baked_source_sha']==new
assert record['raw_sha']==RAW_SHA and sha(source/RAW)==RAW_SHA
assert record['baked_scene']=='res://'+SCN
assert record['source_fingerprint']=={'fingerprint':FINGERPRINT,'nodes':36,'meshes':19,'triangles':45836,'material_slots':31}
assert runtime['a136r3_exact_combine_bake']['baked_stage_sha']==new and runtime['a136r3_exact_combine_bake']['source_raw_sha']==RAW_SHA and runtime['a136r3_exact_combine_bake']['source_fingerprint']==FINGERPRINT
assert runtime['a136r3_exact_combine_bake']['canonical_scene']==SCN
assert literal_normalized_sha((stage/REC).read_bytes(),new,OLD)==expected[REC]
assert literal_normalized_sha((stage/MAN).read_bytes(),new,OLD)==expected[MAN]
diag=out.parent/'a112-failure-diagnostics'
assert sha(diag/'a136r3_exact_canonical_reload.log')==RELOAD_SHA
assert sha(diag/'combine-exact-a136-platforms.json')==actual[PLAT]==PLATFORM_SHA
assert sha(diag/'combine-exact-a136.json')==actual[REC]
assert literal_normalized_sha((diag/'a136r3_exact_combine_bake.log').read_bytes(),new,OLD)==BAKE_LOG_SHA
serialization={'exception_paths':sorted(exceptions),'actual_differences':sorted(different),'other_exact_count':len(names-exceptions),'live_scene_sha':new,'s32_scene_sha':OLD,'normalized_receipt_sha':expected[REC],'normalized_manifest_sha':expected[MAN],'canonical_reload_sha':RELOAD_SHA,'platform_attestation_sha':PLATFORM_SHA,'normalized_raw_bake_log_sha':BAKE_LOG_SHA,'source_raw_sha':RAW_SHA,'actual_semantic_fingerprint':FINGERPRINT,'literal_one_field_each':True}
print('S37R2_EXACT_GENERATED_SERIALIZATION_SCOPE_PASS',json.dumps(serialization,sort_keys=True))

for n in ['estate_lighting_a55.gd','house_a100_interior_r4_candidate.gd','assets/generated/house-interior-a100/house-plan-r4.json']:
 assert sha(source/n)==expected[n],n
manifest=json.loads((root/'source-manifest.json').read_text())
for n,v in manifest.items():
 p=root/'native'/n
 assert not (stage/n).exists() and sha(p)==v['sha256'] and p.stat().st_size==v['bytes']
for n in manifest:shutil.copy2(root/'native'/n,stage/n)
assert all(sha(stage/n)==v for n,v in actual.items())
(out/'canonical-pre.json').write_text(json.dumps(actual,indent=2)+'\n')
(out/'stage-receipt.json').write_text(json.dumps({'stage_only':True,'source_head':head,'assets':815,'canonical':1347,'source_plan_sha':expected['assets/generated/house-interior-a100/house-plan-r4.json'],'source_lighting_sha':expected['estate_lighting_a55.gd'],'qa_only_files':sorted(manifest),'generated_serialization_scope':serialization},indent=2)+'\n')
print('S37_EXACT_1347_SOURCE_STAGE_OVERLAY_READY')
