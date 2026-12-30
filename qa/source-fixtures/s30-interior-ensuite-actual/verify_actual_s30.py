import pathlib as P,json,sys,hashlib
from PIL import Image
out=P.Path(sys.argv[1]);proof=lambda v,m:json.loads((out/v/m/'proof.json').read_text())
a,b=proof('baseline','physical'),proof('candidate','physical')
for q,v,num in [(a,'baseline',108),(b,'candidate',107)]:
 assert q['variant']==v and q['physical_success'] and not q['legacy_migration_claimed']
 c=q['contracts_new'];assert c==q['contracts_continue'] and c['wall_total']==num and len(c['exterior'])==58 and len(c['gables'])==4 and c['fixture_count']==45 and len(c['anchors'])==51
 assert q['saved_door_state']==q['continue_door_state']
 assert [s['open'] for s in q['door_sweeps']]==[True,False]
 assert all(s['actual_input_E'] and s['actual_ray'] and s['samples']>=5 and s['unique_transforms']>=3 and not s['unrelated_collision_hits'] for s in q['door_sweeps'])
 assert len(q['routes'])==3 and all(p['error_m']<=.14 and p['actual_travel_m']>0 for r in q['routes'] for p in r['points'])
 vis=proof(v,'visual');assert vis['visual_success'] and vis['rendered_actual_staged_not_recorded_continuous_play'] and vis['contracts_visual']==c
 for s in vis['views']:
  p=out/v/'visual'/(s['name']+'.png'); assert Image.open(p).size==tuple(s['size'])==(1280,720)
for key in ['exterior','gables','white','trim','fixture_count','anchors','other_doors','door_id','source_footprint']:assert a['contracts_new'][key]==b['contracts_new'][key],key
av,bv=proof('baseline','visual'),proof('candidate','visual')
for id in ['master-closed','master-open']:
 x=next(s for s in av['views'] if s['name']==id);y=next(s for s in bv['views'] if s['name']==id);assert x['camera']==y['camera'] and x['clock']==y['clock'],id
print('S30_EXACT_NATIVE_PHYSICAL_AND_STAGED_CAPTURE_COMPLETE_VISUAL_REVIEW_PENDING')
