"""Independent raw PNG verifier of the bounded native same-value mask refresh."""
from pathlib import Path
import json,sys,math,hashlib
from PIL import Image
out=Path(sys.argv[1]);method=sys.argv[2];driver={'mobile':'vulkan','gl_compatibility':'opengl3'}[method]
p=json.loads((out/'proof.json').read_text())
assert p['renderer']==method and p['driver']==driver and any(x in p['adapter'].lower() for x in ('llvmpipe','lavapipe'))
assert p['vendor'] and p['api'] and p['rendering_device_present']==(method=='mobile')
assert method!='mobile' or p['adapter_type']==4
assert p['force_vertex_shading'] is False and p['gl_max_per_object']==8
assert p['engine']['major']==4 and p['engine']['minor']==8
assert p['source_only'] and p['fixture_not_estate'] and p['no_production_changes'] and p['fixture_lights_per_kind']==9
assert p['failures']==[],p['failures']
assert p['only_same_value_setter_at_two_tick_rank_crossing'] and p['ratio_threshold']==.90 and p['required_consecutive_ticks']==2 and p['fixture_incremental_setup_cpu_ms_budget']==1.0
def expected(kind):
 out=[kind+'-zero']+[kind+'-single-%02d'%i for i in range(9)]+[kind+'-initial-all',kind+'-baseline-idle']
 for direction,cross in [('forward',3),('reverse',5)]:
  for i in range(1,6):
   out.append(kind+'-'+direction+'-energy-%d'%i)
   if i==cross:out.extend([kind+'-'+direction+'-first-refresh',kind+'-'+direction+'-stable-after'])
 return out+[kind+'-final-idle']
ids=expected('omni')+expected('spot')
assert [r['id'] for r in p['captures']]==ids and len(ids)==54
def center(b):return [x+s*.5 for x,s in zip(b['position'],b['size'])]
def intersects(a,b):return all(x<y+v and y<x+u for x,u,y,v in zip(a['position'],a['size'],b['position'],b['size']))
def rank(s):
 assert s['receiver_layer']==1 and len(s['lights'])==9 and [r['id'] for r in s['lights']]==list(range(9))
 b=s['receiver_aabb_numeric'];r=[]
 for x in s['lights']:
  z=x['world_aabb_numeric'];hit=intersects(b,z);assert hit==x['actual_AABB_overlap']
  score=math.dist(center(b),center(z))/max(.01,x['range']*x['energy'])
  assert math.isclose(score,x['score'],rel_tol=2e-5,abs_tol=2e-5)
  if x['visible'] and hit and (x['mask']&1):r.append((score,x['id']))
 return sorted(i for _,i in sorted(r)[:8])
def sample(row):
 f=out/(row['id']+'.png');im=Image.open(f);assert im.size==(720,540) and row['size']==[720,540] and row['pixel_format']=='RGB8' and row['actual_native']
 im=im.convert('RGB');centers=row['pixel_centers'];assert len(centers)==9 and len({tuple(x) for x in centers})==9
 vals=[]
 for x,y in centers:
  assert 3<=x<717 and 3<=y<537
  a=im.crop((x-2,y-2,x+3,y+3));vals.append(sum(sum(rgb) for rgb in a.getdata())/(25*3*255))
 assert max(abs(a-b) for a,b in zip(vals,row['values']))<.00001, row['id']
 assert rank(row['state'])==row['state']['predicted_top8'],row['id']
 return vals,hashlib.sha256(f.read_bytes()).hexdigest()
rows={r['id']:r for r in p['captures']}
decoded={k:sample(v) for k,v in rows.items()}
def values(n):return decoded[n][0]
def remove_dynamic(x,ignore_mask=False):
 d=dict(x);d.pop('energy');d.pop('score')
 if ignore_mask:d.pop('mask')
 return d
reports=[]
for kind in ('omni','spot'):
 z=values(kind+'-zero');assert max(z)<.025
 s=[]
 for i in range(9):
  v=values(kind+'-single-%02d'%i)
  assert v[i]-z[i]>=.05 and all(abs(v[j]-z[j])<=.025 for j in range(9) if j!=i)
  s.append(v[i])
 def obs(id):
  v=values(id);return [i for i in range(9) if v[i]-z[i]>(s[i]-z[i])*.5]
 def verify_obs(id):
  a=obs(id);assert a==rows[id]['observed_ids'],id;return a
 initial=kind+'-initial-all';ini=verify_obs(initial);assert ini==list(range(8))==rows[initial]['state']['predicted_top8']
 initial_state=rows[initial]['state'];assert verify_obs(kind+'-baseline-idle')==ini and rows[kind+'-baseline-idle']['state']==initial_state
 k=p[kind];assert k['source_mask_values_never_changed_after_controls'] and k['visibility_never_changed_after_controls']
 assert k['source_fixed_shadow_enabled_count']==(2 if kind=='spot' else 0) and k['fixed_shadow_caster_count']==(2 if kind=='spot' else 0)
 assert sum(bool(x['shadow']) for x in initial_state['lights'])==k['source_fixed_shadow_enabled_count']
 assert len(initial_state['fixed_shadow_casters'])==k['fixed_shadow_caster_count'] and all(x['layer']==1 and x['visible'] and x['shadow']==1 for x in initial_state['fixed_shadow_casters'])
 recorded=k['checks'];assert len(recorded)==10
 actual_events=[];current=ini.copy();ci=0
 for direction,cross,source_id in [('forward',3,8),('reverse',5,0)]:
  crossing_ticks=0;last_candidate=None
  for step in range(1,6):
   id=kind+'-'+direction+'-energy-%d'%step;row=rows[id];prediction=row['state']['predicted_top8'];actual=verify_obs(id)
   assert actual==current,(id,actual,current)
   assert all(remove_dynamic(x)==remove_dynamic(y) for x,y in zip(row['state']['lights'],initial_state['lights'])),id
   assert all(x['visible'] and x['mask']==1 and x['caster_mask']==1 for x in row['state']['lights'])
   assert row['state']['receiver_aabb_numeric']==initial_state['receiver_aabb_numeric'] and row['state']['camera']==initial_state['camera'] and row['state']['fixed_shadow_casters']==initial_state['fixed_shadow_casters']
   added=list(set(prediction)-set(current));removed=list(set(current)-set(prediction));candidate=None
   if len(added)==len(removed)==1:
    n,o=added[0],removed[0];ratio=row['state']['lights'][n]['score']/row['state']['lights'][o]['score']
    if ratio<=.90:candidate=n
   crossing_ticks=crossing_ticks+1 if candidate is not None and candidate==last_candidate else (1 if candidate is not None else 0)
   last_candidate=candidate
   fire=crossing_ticks>=2
   check=recorded[ci];ci+=1
   assert check['direction']==direction and check['step']==step and check['observed_before']==actual and check['predicted']==prediction and check['candidate_consecutive']==crossing_ticks and check['same_value_setter_fired']==fire
   assert fire==(step==cross),(direction,step,fire)
   if not fire:continue
   assert candidate==source_id
   first_id=kind+'-'+direction+'-first-refresh';stable_id=kind+'-'+direction+'-stable-after';first=rows[first_id];stable=rows[stable_id]
   assert row['state']==first['state']==stable['state'],first_id
   assert first['timing']['frames_waited']==1 and stable['timing']['frames_waited']==4
   aa=verify_obs(first_id);bb=verify_obs(stable_id);assert aa==bb==prediction
   e=k['same_value_events'][len(actual_events)]
   assert e['changed_source_id']==source_id and e['direction']==direction and e['step']==cross and e['setter_value_before']==e['setter_value_after']==1 and e['same_source_state_before_after_first_stable'] and e['all_visible']
   assert e['setter_us']>=0 and e['before']==actual and e['after_first']==aa and e['after_stable']==bb and e['first_frame_timing']==first['timing']
   actual_events.append(e);current=aa;last_candidate=None;crossing_ticks=0
  assert current==(list(range(1,9)) if direction=='forward' else list(range(8)))
 assert verify_obs(kind+'-final-idle')==ini and rows[kind+'-final-idle']['state']==initial_state
 assert len(actual_events)==2 and len(k['idle_timing_samples'])==24
 idle=sorted(float(t['frame_setup_cpu_ms']) for t in k['idle_timing_samples']);events=sorted(float(e['first_frame_timing']['frame_setup_cpu_ms']) for e in actual_events)
 assert all(math.isfinite(x) and x>=0 for x in idle+events)
 assert max(idle)>0 and max(events)>0, 'unmeasured fixture CPU timing'
 ip=idle[math.ceil(.95*len(idle))-1];ep=events[math.ceil(.95*len(events))-1];delta=max(0.,ep-ip)
 assert math.isclose(ip,k['idle_setup_cpu_p95_ms'],abs_tol=1e-6) and math.isclose(ep,k['event_setup_cpu_p95_ms'],abs_tol=1e-6) and math.isclose(delta,k['incremental_setup_cpu_ms'],abs_tol=1e-6)
 assert delta<=1.0,(kind,delta)
 reports.append({'kind':kind,'events':actual_events,'idle_setup_cpu_p95_ms':ip,'event_setup_cpu_p95_ms':ep,'incremental_setup_cpu_ms':delta,'fixed_shadow_enabled_count':k['source_fixed_shadow_enabled_count'],'fixed_shadow_caster_count':k['fixed_shadow_caster_count'],'no_estate_performance_claim':True})
result={'actual_method':method,'driver':driver,'adapter':p['adapter'],'captures':54,'raw_png_sha256':{n:v[1] for n,v in decoded.items()},'results':reports,'source_only':True,'estate_claim':False,'visual_acceptance':False}
(out/'independent-pixel-receipt.json').write_text(json.dumps(result,indent=2)+'\n')
print('S35_INDEPENDENT_SAME_MASK_REFRESH_NATIVE_PASS',method,json.dumps(reports))
