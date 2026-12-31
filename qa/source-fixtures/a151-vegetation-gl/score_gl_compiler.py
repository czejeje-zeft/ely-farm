import sys,json
from pathlib import Path
import numpy as np
from PIL import Image
p=Path(sys.argv[1]);j=json.loads((p/'actual-marker-compiler.json').read_text())
assert j['actual_native'] and j['method']=='gl_compatibility' and j['source_resources_unchanged']
im=np.asarray(Image.open(p/'actual-marker-compiler.png').convert('RGB'),dtype=float)
assert im.shape==(480,640,3)
colors=np.array([m['rgb'] for m in j['marker_samples']])*255
assert len(colors)==13 and np.min(np.linalg.norm(colors[:,None,:]-colors[None,:,:]+np.eye(len(colors))[:,:,None]*1000,axis=2))>15
# Every generated owner marker must be visible and distinct; alpha cutout corner
# must expose background, not marker color. World alpha coverage measured separately.
for m in j['marker_samples']:
 assert np.linalg.norm(np.array(m['rgb'])-np.array(m['corner_rgb']))*255>25,m['category']
for row in [0,1]:
 c=[np.array(m['rgb'])@np.array([.2126,.7152,.0722]) for m in j['neutral'] if m['row']==row]
 assert len(c)==3 and c[0]<c[1]<c[2],c
print('VEGETATION_GL_ACTUAL_MARKER_COMPILER_PASS',len(colors))
