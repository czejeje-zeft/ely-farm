from pathlib import Path
import json,sys
from PIL import Image
p=Path(sys.argv[1]);r=json.loads((p/'proof.json').read_text());src=r['source_reference'];stage=json.loads((p/'stage-receipt.json').read_text())
assert r['source_only'] and r['actual_exact_a35_builder'] and not r['actual_full_estate'] and not r['visual_acceptance'] and not r['physical_android']
assert stage['base_commit']=='2dec8ab1d2245c1d79e648ec31b449958afd55cb' and stage['source_exact_count']==19
assert len(src['placements'])==10 and len(src['ports'])==12 and src['collider_count']>0 and src['source_dims_m']==[10,20] and src['shutter']['open'] and src['shutter_fraction']==1
for i in range(1,4):
 assert src['capacities'][f'rice-{i}']['capacity']==src['capacities'][f'maize-{i}']['capacity']==20000
assert r['old_ribs']==2 and r['restored_exact'] and r['candidate_collision_count']==0 and len(r['candidate_shell'])==12
assert r['source_profile_prebaked'] and r['baked_tile_count']>0
profile=json.loads((p/'profile.json').read_text());assert profile['baked_exact_source'] and profile['profile_float32_sha256']=='8730ea3f46f68f2277aa029e22ce8f498aa1049d6a432e627b63087f05b0c63e'
assert [x['name'] for x in r['shots']]==['exterior-original','entry-close-original','roof-original','exterior-candidate','entry-close-candidate','roof-candidate']
assert all(x['protected_exact'] and x['draw_calls']>0 for x in r['shots'])
for i in range(3):
 a,b=r['shots'][i],r['shots'][i+3]
 assert a['camera']==b['camera'] and not a['lod'] and b['lod']['baked_selection']
 assert sum(b['lod']['counts'])==r['baked_tile_count'] and b['lod']['total_triangles']<=3500 and b['lod']['surfaces']<=3
 assert b['draw_calls']-a['draw_calls']<=20
assert r['shots'][4]['lod']['counts'][0]>0
for x in r['shots']:
 im=Image.open(p/(x['name']+'.png'));assert im.size==(1280,720) and im.getbbox()
 assert max(ch[1]-ch[0] for ch in im.convert('RGB').getextrema())>50
print('FB01R2_EXACT_A35_SOURCE_BAKED_LOD_AB_REVIEW_REQUIRED')
