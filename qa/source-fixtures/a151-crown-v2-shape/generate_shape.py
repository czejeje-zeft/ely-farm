"""Generate exact previously archived V2 locally from already-staged, pinned Eco source. Never write production/tracked assets."""
import sys,pathlib,hashlib,json,shutil,subprocess,os,numpy,scipy
from pathlib import Path
assert numpy.__version__=='2.3.5' and scipy.__version__=='1.17.0'
assert len(sys.argv)==4
stage=Path(sys.argv[1]).resolve();work=Path(sys.argv[2]).resolve();out=Path(sys.argv[3]);src=Path(__file__).resolve().parent
p=stage/'assets/generated/tree-a26';assert p.is_dir();pins=json.load(open(src/'source-pins.json'));assert len(pins)==10
for k,(git,sha) in pins.items():
 b=(p/k).read_bytes();assert hashlib.sha256(b).hexdigest()==sha and hashlib.sha1(('blob '+str(len(b))+'\0').encode()+b).hexdigest()==git,k
work.mkdir(parents=True,exist_ok=False)
for name in ['island02-card-rebake','crown-island02-hierarchy','crown-island02-winding-review','crown-island02-v2-twig-frame-correction']:(work/name).mkdir()
for k in pins:(work/'island02-card-rebake'/k).symlink_to(p/k)
shutil.copy2(src/'author.py',work/'crown-island02-hierarchy/author.py');shutil.copy2(src/'correct.py',work/'crown-island02-v2-twig-frame-correction/correct.py');shutil.copy2(src/'winding-receipt.json',work/'crown-island02-winding-review/receipt.json')
subprocess.run([sys.executable,'author.py'],cwd=work/'crown-island02-hierarchy',check=True);v2=work/'crown-island02-hierarchy/candidate.glb';assert hashlib.sha256(v2.read_bytes()).hexdigest()=='b12bd3d1de87bf532142ca046ff2b37c03a2a27d09dffdf3210c15991c7cb402'
subprocess.run([sys.executable,'correct.py'],cwd=work/'crown-island02-v2-twig-frame-correction',check=True)
corrected=work/'crown-island02-v2-twig-frame-correction/candidate-v2-twig-frame.glb';sha=hashlib.sha256(corrected.read_bytes()).hexdigest();assert sha=='0a722a8f980dbf4e603b7c52b7de6416ebfbc11e80aa39c8ef1112303e9e038a'
dst=p/'island_tree_02-crown-v2-qa.glb';assert not dst.exists();shutil.copy2(corrected,dst);assert hashlib.sha256(dst.read_bytes()).hexdigest()==sha
for k,(_,h) in pins.items():assert hashlib.sha256((p/k).read_bytes()).hexdigest()==h,k
receipt={'scope':'temporary QA-only #6 shape asset; no material or source-light correction','source_pins':pins,'python':sys.version,'numpy':numpy.__version__,'scipy':scipy.__version__,'generated_stage_path':str(dst.relative_to(stage)),'generated_sha256':sha,'bytes':dst.stat().st_size,'v2_generator':json.load(open(work/'crown-island02-hierarchy/receipt.json')),'local_frame_correction':json.load(open(work/'crown-island02-v2-twig-frame-correction/receipt.json')),'all_existing_stage_source_bytes_exact':True,'native_import_or_visual_acceptance':False}
out.write_text(json.dumps(receipt,indent=2)+'\n');print('CROWN_EXACT_V2_GENERATED_STAGED_ONLY_PASS',sha)
