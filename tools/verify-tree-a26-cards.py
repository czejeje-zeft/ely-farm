from pathlib import Path
from PIL import Image
import json,hashlib,numpy as np
p=Path('assets/source-tree-a26');m=json.loads((p/'manifest.json').read_text(encoding='utf-8'));data=json.loads((p/'card-metrics.json').read_text(encoding='utf-8'));records=[]
assert len(data)==8
for file,info in data.items():
 f=p/file;im=Image.open(f).convert('RGBA');a=np.asarray(im)[:,:,3];assert im.size==(1024,1024) and a.min()==0 and a.max()==255 and .01<(a>127).mean()<.85 and info['actual_native_render']
 records.append({'file':file,'sha256':hashlib.sha256(f.read_bytes()).hexdigest(),'source':'Actual isolated native orthographic render of '+info['source_model'],'alpha_mask':True,'normal_map':False,'license':'CC0','coverage_true':float((a>127).mean()),'root_anchor':info['source_root_anchor']})
f=p/'card-metrics.json';records.append({'file':f.name,'sha256':hashlib.sha256(f.read_bytes()).hexdigest(),'source':'Actual native renderer metadata','license':'CC0'})
m['files']=[v for v in m['files'] if v['file'] not in {v['file'] for v in records}]+records
(p/'manifest.json').write_text(json.dumps(m,indent=2)+'\n',encoding='utf-8');print('A26_TREE_CARDS_VERIFIED',len(records)-1)
