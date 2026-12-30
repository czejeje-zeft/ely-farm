import pathlib as P,sys,json,hashlib,subprocess,shutil
source,stage,fixture,out=map(lambda x:P.Path(x).resolve(),sys.argv[1:])
assert source!=stage and source not in stage.parents and stage not in source.parents
assert out.is_dir() and stage not in out.parents and not (out/'stage-receipt.json').exists()
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def blob(p):return subprocess.check_output(['git','hash-object',str(p)],text=True).strip()
runtime=json.loads((stage/'a136-runtime-manifest.json').read_text())
assert len(runtime['assets'])==815 and runtime['startup']=='menu_integrated_a124_farm_life_review.tscn'
assert sha(stage/'project.godot')=='da6182e00d4e73995016374bc69b9cfe10b03ac5d4fea92c9b88c355a5084bf7'
assert blob(source/'project.godot')=='2e2c97bf6fcf52d08741984131226ab56d7aa0fb'
pre=json.loads((fixture/'r5-preimages.json').read_text())
for n,b in pre.items():assert blob(source/n)==b and blob(stage/n)==b,n
plan='assets/generated/house-interior-a100/house-plan-r4.json'
assert blob(stage/plan)=='7810fde1819a331ec87906237aaac1f30bc8f1ef'
assert sha(stage/plan)=='9ca6adb3596a375aaa67f02bdc9b92e0a0fdd76c60077f1b6343d472da568985'
candidate=fixture/'house-plan-candidate.json'
assert sha(candidate)=='9c412fafd39a193d7479dee5d7ad1be496fe437a1a968ca893abfb8fe63988f4'
names=set(runtime['assets'])|set(runtime['data'])|set(runtime['scripts'])|set(runtime['scenes'])|set(runtime['shaders'])|{'a136-runtime-manifest.json','project.godot'}
assert len(names)==1347 and plan in names
hashes={n:sha(stage/n) for n in sorted(names)}
(out/'canonical-pre.json').write_text(json.dumps(hashes,indent=2)+'\n')
for n,row in json.loads((fixture/'source-manifest.json').read_text()).items():
 p=fixture/'native'/n;assert not (stage/n).exists() and sha(p)==row['sha256'] and p.stat().st_size==row['bytes'];shutil.copy2(p,stage/n)
(out/'stage-receipt.json').write_text(json.dumps({'stage_only':True,'assets':815,'canonical':len(names),'candidate_plan_sha':sha(candidate),'source_plan_sha':sha(stage/plan)},indent=2)+'\n')
