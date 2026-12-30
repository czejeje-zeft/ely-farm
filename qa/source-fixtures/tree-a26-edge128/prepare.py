from pathlib import Path
import hashlib,json,shutil,subprocess,sys,re
from PIL import Image
P=Path; here=P(__file__).resolve().parent; stage=P(sys.argv[1]); source=P(sys.argv[2]); phase=sys.argv[3]
pins=json.loads((here/'pins.json').read_text()); h=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
if phase=='copy':
 stage.mkdir(parents=True,exist_ok=True);(stage/'fixture/assets').mkdir(parents=True);(stage/'fixture/out').mkdir()
 for name,sha in pins['files'].items():
  p=source/name;assert h(p)==sha,name;shutil.copy2(p,stage/name);shutil.copy2(p,stage/'fixture/assets'/name)
 for name in ['coverage.gd','mips.gd','project.godot']:shutil.copy2(here/name,stage/'fixture'/name)
 for name in ['dilate.py','score.py']:shutil.copy2(here/name,stage/name)
 subprocess.run([sys.executable,'dilate.py'],cwd=stage,check=True)
 candidate='island_tree_02-leaves-edge128-alphaexact.png';src='a26-shared-9b80d530ea9c61a6c946-alpha.png'
 assert hashlib.sha256(Image.open(stage/src).convert('RGBA').tobytes()).hexdigest()==pins['source_rgba_sha256']
 assert hashlib.sha256(Image.open(stage/candidate).convert('RGBA').tobytes()).hexdigest()==pins['candidate_rgba_sha256']
 shutil.copy2(stage/candidate,stage/'fixture/assets'/candidate)
 print("TREE_EDGE128_SOURCE_EXACT_RGBA_PASS",len(pins['files']))
elif phase=='tune':
 for p in (stage/'fixture/assets').glob('*.import'):
  s=p.read_text()
  if 'importer="texture"' not in s:continue
  for k,v in [('process/size_limit','2048'),('compress/mode','2'),('compress/high_quality','false'),('detect_3d/compress_to','0'),('mipmaps/generate','true')]:s=re.sub(r'(?m)^'+re.escape(k)+'=.*$',k+'='+v,s)
  p.write_text(s)
 src=stage/'fixture/assets/a26-shared-9b80d530ea9c61a6c946-alpha.png.import'; cand=stage/'fixture/assets/island_tree_02-leaves-edge128-alphaexact.png.import'
 h0,_,_=cand.read_text().partition('[params]\n');_,_,params=src.read_text().partition('[params]\n');cand.write_text(h0+'[params]\n'+params)
 assert cand.read_text().partition('[params]\n')[2]==src.read_text().partition('[params]\n')[2]
 print('TREE_EDGE128_IMPORT_S3TC_POLICY_EXACT')
else: raise ValueError(phase)
