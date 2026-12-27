from pathlib import Path
import json, numpy as np
from PIL import Image
root=Path(__file__).resolve().parent
p=root.parent/'estate-plan'/'agroforest07.py'
ns={'__file__':str(p)}
exec(p.read_text().split('# Store updated points')[0],ns)
mask=ns['mask']; names=ns['names']; areas=ns['areas']
# Physical color palette, texture noise & vegetation rows; every raster pixel uses the Rev07 mask.
colors={'grass':'#648849','legume':'#73914a','feedcrop':'#a2a36a','ubi':'#78934a','chili':'#718a47','beans':'#749c55','pumpkin':'#90a956','greenhouse':'#91b2a6','nursery':'#9baa6f','sela_feed':'#5e854e','sela_food':'#9b9959','plantbase':'#957c51','solarforage':'#668a50','solartech':'#aaa898','apiary':'#98a868','buffer':'#7c985d','home':'#95a568','road':'#ad9b7d','farm':'#b3a286','mill':'#b3a28e','protein':'#b1c1aa','edge':'#8e9760','pack':'#b4a08d'}
scale=4
rgb=np.array([[int(colors.get(k,'#9ba16c')[i:i+2],16) for i in (1,3,5)] for k in names],dtype=float)
pix=np.repeat(np.repeat(mask,scale,axis=0),scale,axis=1);a=rgb[pix]
yy,xx=np.indices(pix.shape);rng=np.random.default_rng(3933);a+=rng.normal(0,2.5,pix.shape)[:,:,None]
for k in ('feedcrop','grass','legume','ubi','chili','beans','pumpkin','sela_feed','sela_food'):
 v=(pix==names.index(k)); row=(xx%int(scale*(1.25 if k!='feedcrop' else 2.5)))==0
 a[v & row]*=.82
 a[v & ((yy%23)==0)]*=1.03
Image.fromarray(np.clip(a,0,255).astype('uint8')).save(root/'dist'/'ground.jpg',quality=89)
data={'points':ns['pts'],'beds':ns['beds'],'areas':areas,'zones':{k:list(v) for k,v in ns['zones'].items()},'fish':[('Sepat','west',38,40),('Lele','west',149,30),('Gabus','west',194,30),('Gurame','north',90,40),('Nila','north',194,40)],
'fields':{'Rumput':areas['grass'],'Legum':areas['legume'],'Padi/jagung/kedelai':areas['feedcrop'],'Tanaman sela':areas['sela_feed']+areas['sela_food'],'Agrivoltaik':areas['solarforage']},'revision':'07'}
(root/'dist'/'data.js').write_text('export default '+json.dumps(data,ensure_ascii=False,separators=(',',':'))+';')
print('points',len(data['points']),'area',sum(areas.values()))
