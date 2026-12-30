import sys,pathlib,json,hashlib
import numpy as np
from PIL import Image
p=pathlib.Path(sys.argv[1]);r=json.loads((p/'shadow-control-receipt.json').read_text())
base=json.loads((p/'factorial-pixel-receipt.json').read_text())
assert base['same_source_baseline_verified'] and base['neutral_reference_verified'] and base['mode']=='baseline'
assert r['source_only'] and r['card_control']['unobstructed'] and r['card_control']['all_owner_lighting_controls_restored']
def im(name):
 a=np.array(Image.open(p/(name+'.png')).convert('RGB'),dtype=np.int16);assert a.shape==(720,1280,3)
 return a
def marker(a,i=0):
 x,y,z=a.transpose(2,0,1)
 if i==0:return (x>200)&(y<70)&(z>200)
 if i==1:return (x<70)&(y>200)&(z>200)
 return (x>200)&(y<100)&(z<70)
def stat(a):
 return {'mean_rgb':a.mean(0).tolist(),'median_rgb':np.median(a,axis=0).tolist(),'luma_p95':float(np.quantile(a.mean(1),.95)),'near_white_clip_n':int((a.min(1)>240).sum())}
def read_state(row,shadow,k):
 assert row['shadow_enabled']==shadow and row['direct_specular']==0 and row['reflection_source']==1
 assert abs(row['ambient']-(.370000004768372 if k[0]=='1' else 0))<1e-6
 assert abs(row['direct']-(.622542321681976 if k[1]=='1' else 0))<1e-6
cards=r['card_control'];assert len(cards['inputs'])==3
for shadow in [True,False]:
 for k in ['000','100','010','110']:read_state(cards['probes'][('on-' if shadow else 'off-')+k],shadow,k)
assert np.array_equal(im('cards-on-110'),im('cards-restored-110'))
out={'source_baseline_pass':True,'source_only':True,'cards':[],'animals':[]};mcard=im('cards-marker');black=im('cards-on-000')
for i,x in enumerate(cards['inputs']):
 assert x['texture_sha']==['e00d350d41b1ec04fca2e5a16cf858ceebf2a0d0c0dabf02ce50fcd58cfc29b4','e435519edaaa4ebae9e2e487c656bfa6c58b5deed5ff7fbd41675e7e8efc2a0b','1fd4868b5e04ae7c13e25b8fbe71b7d5804f7670235da1ebd027215dd0e51756'][i]
 assert x['srgb8']==[118,188,243][i] and x['normal_dot_sun']>.99999 and x['no_shadow_caster'] and x['no_gi']
 # Use actual owner marker and difference against black; restrict to expected central band.
 m=marker(mcard,i)&(np.abs(mcard-black).max(2)>8)
 ys,xs=np.where(m);n=int(m.sum())
 assert 5000<=n<=7500 and 270<=ys.min()<ys.max()<=450 and [470,590,690][i]<xs.mean()<[590,690,810][i],(i,n,ys.min(),ys.max(),xs.mean())
 # A flat controlled surface must have equivalent ambient-only/direct-only
 # response with either shadow state. This is the physical attenuation witness.
 states={}
 for shadow in ['on','off']:
  for k in ['000','100','010','110']:states[shadow+'-'+k]=stat(im('cards-'+shadow+'-'+k)[m])
 component={}
 for k in ['000','100','010']:
  d=np.abs(im('cards-on-'+k)[m]-im('cards-off-'+k)[m])
  component[k]={'mean_abs':float(d.mean()),'p99_abs':float(np.quantile(d,.99))}
  assert component[k]['mean_abs']<=1.5 and component[k]['p99_abs']<=3,(i,k,component[k])
 u=stat(im('cards-unshaded')[m])
 assert np.max(np.abs(np.array(u['median_rgb'])-np.array([152,220,254][i])))<=2,(i,u)
 delta=np.array(states['on-110']['median_rgb'])-np.array(states['off-110']['median_rgb'])
 out['cards'].append({'srgb8':x['srgb8'],'owner_n':n,'no_shadow_component_parity':component,'states':states,'unshaded':u,'combined_shadow_on_minus_off_rgb':delta.tolist(),'combined_shadow_on_minus_off_luma':float(delta.mean())})
for a in r['animal_splits']:
 t=a['species'];assert a['source_material_geometry_restore'];q=a['full_shadow_off_111'];assert not q['shadow_enabled'] and q['direct_specular']==1 and q['reflection_source']==0 and abs(q['ambient']-.370000004768372)<1e-6 and abs(q['direct']-.622542321681976)<1e-6;read_state(a['probes']['on-110'],True,'110');read_state(a['probes']['off-110'],False,'110')
 m=marker(im(t+'-marker'));assert np.array_equal(im(t+'-111'),im(t+'-restored'))
 stats={k:stat(im(t+'-'+k)[m]) for k in ['111','on-110','off-110','off-111']}
 out['animals'].append({'species':t,'owner_n':int(m.sum()),'states':stats,'self_shadow_confound':True,'not_production':True})
# A high reflectance contrast establishes display transfer interaction on
# unoccluded cards, not simply loss of animal self-shadow.
out['mechanism_gate']=out['cards'][2]['combined_shadow_on_minus_off_luma']>=10
(out_dir:=p/'shadow-topology-pixel-receipt.json').write_text(json.dumps(out,indent=2)+'\n')
print(json.dumps(out))
assert out['mechanism_gate'],'No meaningful isolated transfer interaction; HOLD'
print('LIVESTOCK_SHADOW_TOPOLOGY_ACTUAL_PASS')
