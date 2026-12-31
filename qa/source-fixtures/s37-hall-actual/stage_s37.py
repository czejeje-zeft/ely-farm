"""Validate exact original source/stage and copy only the three QA additions."""
import hashlib,json,pathlib as P,subprocess,shutil,sys
root=P.Path(__file__).resolve().parent
source,stage,out=map(lambda v:P.Path(v).resolve(),sys.argv[1:])
assert source.is_dir() and stage.is_dir() and source!=stage and source not in stage.parents and stage not in source.parents
assert stage!=out and stage not in out.parents and source not in out.parents
assert not (out/'proof.json').exists() and not (out/'stage-receipt.json').exists()
out.mkdir(parents=True,exist_ok=True)
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
head=subprocess.check_output(['git','-C',str(source),'rev-parse','HEAD'],text=True).strip()
if head not in ('2dec8ab1d2245c1d79e648ec31b449958afd55cb','caea63df72ff3ea9d209fa47c5d3415c21d728e6'):
 parent=subprocess.check_output(['git','-C',str(source),'rev-parse','HEAD^'],text=True).strip()
 assert parent=='caea63df72ff3ea9d209fa47c5d3415c21d728e6',('direct S32 parent required',head,parent)
 changes=subprocess.check_output(['git','-C',str(source),'diff','--name-status','HEAD^','HEAD'],text=True).splitlines()
 paths=[".github/workflows/native-s37-hall-actual.yml","qa/source-fixtures/s37-hall-actual/README.md","qa/source-fixtures/s37-hall-actual/canonical-pre-s32.json","qa/source-fixtures/s37-hall-actual/native/qa_hall_s37.gd","qa/source-fixtures/s37-hall-actual/native/qa_hall_s37.tscn","qa/source-fixtures/s37-hall-actual/native/qa_parse_guard_s37.gd","qa/source-fixtures/s37-hall-actual/native_watchdog_s37.py","qa/source-fixtures/s37-hall-actual/run_s37.sh","qa/source-fixtures/s37-hall-actual/source-manifest.json","qa/source-fixtures/s37-hall-actual/stage_s37.py","qa/source-fixtures/s37-hall-actual/verify_actual_s37.py"]
 assert sorted(changes)==sorted('A\t'+p for p in paths),changes
runtime=json.loads((stage/'a136-runtime-manifest.json').read_text())
names=set(runtime['assets'])|set(runtime['data'])|set(runtime['scripts'])|set(runtime['scenes'])|set(runtime['shaders'])|{'a136-runtime-manifest.json','project.godot'}
assert len(runtime['assets'])==815 and runtime['startup']=='menu_integrated_a124_farm_life_review.tscn' and len(names)==1347
expected=json.loads((root/'canonical-pre-s32.json').read_text())
assert set(expected)==names
different=[n for n in sorted(names) if not (stage/n).is_file() or sha(stage/n)!=expected[n]]
assert not different,('canonical S32 stage mismatch',different)
for n in ['estate_lighting_a55.gd','house_a100_interior_r4_candidate.gd','assets/generated/house-interior-a100/house-plan-r4.json']:
 assert sha(source/n)==expected[n],n
manifest=json.loads((root/'source-manifest.json').read_text())
for n,v in manifest.items():
 p=root/'native'/n
 assert not (stage/n).exists() and sha(p)==v['sha256'] and p.stat().st_size==v['bytes']
for n in manifest:shutil.copy2(root/'native'/n,stage/n)
assert all(sha(stage/n)==v for n,v in expected.items())
(out/'canonical-pre.json').write_text(json.dumps(expected,indent=2)+'\n')
(out/'stage-receipt.json').write_text(json.dumps({'stage_only':True,'source_head':head,'assets':815,'canonical':1347,'source_plan_sha':expected['assets/generated/house-interior-a100/house-plan-r4.json'],'source_lighting_sha':expected['estate_lighting_a55.gd'],'qa_only_files':sorted(manifest)},indent=2)+'\n')
print('S37_EXACT_1347_SOURCE_STAGE_OVERLAY_READY')
