import pathlib as P,sys,json,hashlib,subprocess,shutil
from PIL import Image
source,stage,fixture,out=map(lambda x:P.Path(x).resolve(),sys.argv[1:])
assert source!=stage and source not in stage.parents and stage not in source.parents
assert out.is_dir() and stage not in out.parents and not (out/'stage-receipt.json').exists()
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def blob(p):return subprocess.check_output(['git','hash-object',str(p)],text=True).strip()
runtime=json.loads((stage/'a136-runtime-manifest.json').read_text())
assert len(runtime['assets'])==815 and runtime['startup']=='menu_integrated_a124_farm_life_review.tscn'
assert sha(stage/'project.godot')=='da6182e00d4e73995016374bc69b9cfe10b03ac5d4fea92c9b88c355a5084bf7'
assert blob(source/'project.godot')=='2e2c97bf6fcf52d08741984131226ab56d7aa0fb'
for n,b in json.loads((fixture/'r5-preimages.json').read_text()).items():assert blob(source/n)==b and blob(stage/n)==b,n
plan='assets/generated/house-interior-a100/house-plan-r4.json'
assert blob(stage/plan)=='7810fde1819a331ec87906237aaac1f30bc8f1ef'
assert sha(stage/plan)=='9ca6adb3596a375aaa67f02bdc9b92e0a0fdd76c60077f1b6343d472da568985'
names=set(runtime['assets'])|set(runtime['data'])|set(runtime['scripts'])|set(runtime['scenes'])|set(runtime['shaders'])|{'a136-runtime-manifest.json','project.godot'}
assert len(names)==1347
pre={n:sha(stage/n) for n in sorted(names)}
(out/'canonical-pre.json').write_text(json.dumps(pre,indent=2)+'\n')
maps=stage/'assets/generated/house-a15/materials/marble_01'
for n,b in {'diffuse.jpg':'7df6f1d2df4fdae7ab2c0491a3af93b37cbfa870','nor_gl.jpg':'a5b674566e0a21825430560a9d2fbface233da07','rough.jpg':'d122b4d803da4cd5a9cfc535a4f3bbe61df2bdbe'}.items():assert blob(maps/n)==b,n
derived=stage/'s31-derived';assert not derived.exists()
subprocess.run([sys.executable,str(fixture/'derive_s31.py'),str(maps),str(derived)],check=True)
pixel={'diffuse.png':'3b1bc995355f3fb0e17fc3127400a5db62a15fdbe8b9307f03a6fe799a095da1','nor_gl.png':'f40189bef71a7f72f64702af8c791300c319013308cc3ed3dc85e2decd26bfee','rough.png':'72d0f836878094e2f78fbc30dd9adb2faddc7673585df9be84b8123c841a5eab'}
for n,h in pixel.items():assert hashlib.sha256(Image.open(derived/n).tobytes()).hexdigest()==h,'decoded photo source parity '+n
shutil.copy2(derived/'derivative-receipt.json',out/'derivative-receipt.json')
for n,row in json.loads((fixture/'source-manifest.json').read_text()).items():
 p=fixture/'native'/n;assert not (stage/n).exists() and sha(p)==row['sha256'] and p.stat().st_size==row['bytes'];shutil.copy2(p,stage/n)
assert {n:sha(stage/n) for n in pre}==pre
(out/'stage-receipt.json').write_text(json.dumps({'stage_only':True,'assets':815,'canonical':len(names),'decoded_photo_sha256':pixel,'source_plan_sha':sha(stage/plan)},indent=2)+'\n')
