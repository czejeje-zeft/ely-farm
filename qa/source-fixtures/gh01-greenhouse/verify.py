from pathlib import Path
import json,sys
from PIL import Image
p=Path(sys.argv[1]);r=json.loads((p/'proof.json').read_text());src=r['source_reference'];stage=json.loads((p/'stage-receipt.json').read_text())
assert r['source_only'] and r['actual_exact_a33_builder'] and r['native_raster'] and not r['actual_full_estate'] and not r['visual_acceptance']
assert stage['base_commit']=='2dec8ab1d2245c1d79e648ec31b449958afd55cb' and stage['source_exact_count']==31
assert src['plant_instances']==243 and len(src['beds'])==4 and src['roof_count']==20 and src['roof_triangles']==1280 and src['collider_count']>0 and src['plant_batches']>0
assert [s['name'] for s in r['shots']]==['exterior','eave-close']
assert all(s['source_snapshot_exact'] and s['native_viewport']==[1280,720] and s['draw_calls']>0 for s in r['shots'])
for x in r['shots']:
 im=Image.open(p/(x['name']+'-original.png'));assert im.size==(1280,720);assert im.getbbox()
 assert max(ch[1]-ch[0] for ch in im.convert('RGB').getextrema())>50
print('GH01_BASELINE_NATIVE_EXACT_SOURCE_TWO_ORIGINAL_VIEWS_REVIEW_REQUIRED')
