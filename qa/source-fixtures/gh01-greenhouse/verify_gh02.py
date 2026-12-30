from pathlib import Path
import sys,json
from PIL import Image
p=Path(sys.argv[1]);r=json.loads((p/'proof.json').read_text());src=r['source_reference'];stage=json.loads((p/'stage-receipt.json').read_text())
assert r['source_only'] and r['actual_exact_a33_builder'] and r['native_raster'] and not r['actual_full_estate'] and not r['visual_acceptance'] and not r['physical_android']
assert stage['base_commit']=='2dec8ab1d2245c1d79e648ec31b449958afd55cb' and stage['source_exact_count']==31
assert src['plant_instances']==243 and src['plant_batches']==45 and len(src['beds'])==4 and src['roof_count']==20 and src['roof_triangles']==1280 and src['collider_count']==26
assert r['candidate_owners']==20 and r['restored_exact'] and r['detail']['nodes']==3 and r['detail']['collision_shapes']==0
assert [x['name'] for x in r['shots']]==['exterior-original','eave-close-original','exterior-candidate','eave-close-candidate']
assert all(x['protected_exact'] and x['viewport']==[1280,720] and x['draw_calls']>0 for x in r['shots'])
assert r['shots'][0]['camera']==r['shots'][2]['camera'] and r['shots'][1]['camera']==r['shots'][3]['camera']
for x in r['shots']:
 im=Image.open(p/(x['name']+'.png'));assert im.size==(1280,720) and im.getbbox()
 assert max(ch[1]-ch[0] for ch in im.convert('RGB').getextrema())>50
print('GH02_EXACT_ROOF_SOURCE_AB_REVIEW_REQUIRED')
