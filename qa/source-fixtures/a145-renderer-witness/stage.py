from pathlib import Path
import hashlib,json,shutil,sys,re
P=Path; here=P(__file__).resolve().parent
dst=P(sys.argv[1]);root=P(sys.argv[2]);phase=sys.argv[3]
pins=json.loads((here/'pins.json').read_text())
if phase=='copy':
 dst.mkdir(parents=True,exist_ok=True);(dst/'assets/generated/grass-a24').mkdir(parents=True,exist_ok=True)
 for row in pins:
  p=root/row['path'];b=p.read_bytes()
  assert len(b)==row['size'] and hashlib.sha256(b).hexdigest()==row['sha256'] and hashlib.sha1(b'blob '+str(len(b)).encode()+b'\0'+b).hexdigest()==row['git_blob'],row
  to=dst/'assets/generated/grass-a24'/p.name if p.suffix=='.png' else dst/p.name
  shutil.copy2(p,to)
 for n in ['project.godot','witness.gd','swatch.gdshader']:shutil.copy2(here/n,dst/n)
 print("A145_EXACT_SOURCE_INPUTS",len(pins))
elif phase=='tune':
 for p in (dst/'assets').rglob('*.import'):
  s=p.read_text()
  if 'importer="texture"' not in s:continue
  # Exact A24 stage-native-assets and A106 generic texture import settings.
  for k,v in [('process/size_limit','2048'),('compress/mode','2'),('compress/high_quality','false'),('detect_3d/compress_to','0'),('mipmaps/generate','true')]:
   old=s;s,n=re.subn(r'(?m)^'+re.escape(k)+'=.*$',k+'='+v,s);assert n==1,(p,k)
  if p.name.endswith('-normal.png.import'):s=s.replace('compress/normal_map=0','compress/normal_map=1');assert 'compress/normal_map=1' in s
  p.write_text(s)
 print("A145_EXACT_NATIVE_A24_A106_IMPORT_POLICY")
else:raise ValueError(phase)
