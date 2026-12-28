"""Apply/verify the actual R2.1 approved lunar image import without resampling."""
import argparse,hashlib,re
from pathlib import Path
p=argparse.ArgumentParser();p.add_argument('root',type=Path);p.add_argument('--verify',action='store_true');a=p.parse_args();r=a.root.resolve()
path=r/'assets/generated/lunar-a110/nasa-lroc-color-2k.jpg';assert path.is_file()
assert hashlib.sha256(path.read_bytes()).hexdigest()=='9e011666e0498e712ee82d62bfb98222821daf1905c7feb6dc7f9f1f6a1f61f7'
meta=path.with_suffix('.jpg.import');assert meta.is_file(),meta
s=meta.read_text();policy={'compress/mode':'0','process/size_limit':'0','mipmaps/generate':'false','detect_3d/compress_to':'0'}
for k,v in policy.items():
 pattern=r'(?m)^'+re.escape(k)+r'=.*$';assert len(re.findall(pattern,s))==1,k
 if a.verify:assert re.search(pattern,s)[0]==k+'='+v,(k,re.search(pattern,s)[0])
 else:s=re.sub(pattern,k+'='+v,s)
if not a.verify:meta.write_text(s)
print('A112_LUNAR_EXACT_IMPORT_POLICY_PASS',policy,'verify',a.verify)
