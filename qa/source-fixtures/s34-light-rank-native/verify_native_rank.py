"""Independent raw PNG verifier of the bounded native nine-light calibration."""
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
def expected(kind):
 return [kind+'-zero']+[kind+'-single-%02d'%i for i in range(9)]+[kind+'-initial-all']+[kind+'-energy-only-%d'%i for i in range(1,6)]+[kind+'-mask8-out',kind+'-mask8-restored',kind+'-final-single8',kind+('-range-away' if kind=='omni' else '-cone-away'),kind+'-final-single8-restored']+([kind+'-single8-real-shadow-clear',kind+'-single8-real-shadow-blocked',kind+'-single8-real-shadow-restored'] if kind=='spot' else [])
ids=expected('omni')+expected('spot')
assert [r['id'] for r in p['captures']]==ids and len(ids)==45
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
 def verify_observed(id):
  a=obs(id);assert a==rows[id]['observed_ids'],id;return a
 initial=kind+'-initial-all';ini=verify_observed(initial);assert ini==list(range(8))==rows[initial]['state']['predicted_top8']
 ss=rows[initial]['state'];states=[]
 for step in range(1,6):
  n=kind+'-energy-only-%d'%step;row=rows[n];a=verify_observed(n);pred=row['state']['predicted_top8']
  assert len(a)==8
  assert all(row['state'][k]==ss[k] for k in ('receiver_aabb','receiver_layer','receiver_transform','camera','viewport'))
  assert all(remove_dynamic(x)==remove_dynamic(y) for x,y in zip(row['state']['lights'],ss['lights'])),n
  classification='fresh' if a==pred else ('initial-stale' if a==ini else 'other')
  assert classification==row['selection_class'] and classification!='other'
  states.append({'step':step,'observed':a,'predicted':pred,'classification':classification})
 final=rows[kind+'-energy-only-5']['state'];assert final['predicted_top8']==list(range(1,9))
 masked=kind+'-mask8-out';restored=kind+'-mask8-restored';assert verify_observed(masked)==list(range(8));assert verify_observed(restored)==list(range(1,9))
 for i in range(9):
  a,b,c=final['lights'][i],rows[masked]['state']['lights'][i],rows[restored]['state']['lights'][i]
  assert a['mask']==c['mask']==1 and b['mask']==(2 if i==8 else 1)
  assert a['energy']==b['energy']==c['energy'] and remove_dynamic(a,True)==remove_dynamic(b,True)==remove_dynamic(c,True)
 assert verify_observed(kind+'-final-single8')==[8] and verify_observed(kind+'-final-single8-restored')==[8]
 assert verify_observed(kind+('-range-away' if kind=='omni' else '-cone-away'))==[]
 shadow=None
 if kind=='spot':
  clear=kind+'-single8-real-shadow-clear';blocked=kind+'-single8-real-shadow-blocked';reopen=kind+'-single8-real-shadow-restored'
  assert all(rows[x]['state']['lights'][8]['shadow'] for x in (clear,blocked,reopen))
  assert verify_observed(clear)==[8] and verify_observed(blocked)==[] and verify_observed(reopen)==[8]
  direct=values(clear)[8]-z[8];occluded=values(blocked)[8]-z[8]
  assert occluded<=max(.025,direct*.15)
  shadow={'clear_delta':direct,'blocked_delta':occluded,'restored_delta':values(reopen)[8]-z[8]}
 reports.append({'kind':kind,'initial':ini,'energy_only':states,'mask_out':obs(masked),'dirty_restored':obs(restored),'shadow_control':shadow})
result={'actual_method':method,'driver':driver,'adapter':p['adapter'],'captures':45,'actual_raw_png_sha256':{k:v[1] for k,v in decoded.items()},'results':reports,'source_only':True,'estate_claim':False,'visual_acceptance':False}
(out/'independent-pixel-receipt.json').write_text(json.dumps(result,indent=2)+'\n')
print('S34_INDEPENDENT_NATIVE_PIXEL_RANK_CONTROLS_PASS',method,json.dumps(reports))
