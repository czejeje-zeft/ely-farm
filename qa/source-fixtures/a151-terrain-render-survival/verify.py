"""Strict actual render-survival evidence only; no pixel or readback parity asserted."""
import json,pathlib,sys
p=pathlib.Path(sys.argv[1]);r=json.loads((p/'proof.json').read_text())
phases=['ordinary-scene','instantiate-only','add-hidden-node','material-config','one-small-texture-bank','one-small-region','visible-terrain-draw','hide-terrain-restore','teardown']
rows=[json.loads(x) for x in (p/'milestones.jsonl').read_text().splitlines()]
assert rows==r['milestones']
assert [(x['phase'],x['state']) for x in rows]==[(n,s) for n in phases for s in ['BEGIN','RETURN','END']]
assert all(x['extra']['post_draw_events']>=3 and x['extra']['actual_render_info']['draws']>=1 for x in rows if x['state']=='END')
def disabled(c):
 return c['ok'] and c['mode']==0 and c['manager_exists'] and not c['body_rid_valid'] and c['descendant_shapes']==0 and c['descendant_bodies']==0
attach=next(x['extra'] for x in rows if x['phase']=='add-hidden-node' and x['state']=='RETURN')
assert attach['camera_is_bound'] and attach['layers']==2147483648 and attach['disabled_before_first_await'] and attach['before_disable']['manager_exists'] and disabled(attach['after_disable']) and attach['collision_mode']==0
for n in ['add-hidden-node','material-config','one-small-texture-bank','one-small-region','visible-terrain-draw','hide-terrain-restore']:
 assert disabled(next(x['extra']['collision'] for x in rows if x['phase']==n and x['state']=='END')),n

assert r['actual_native_draw_survival'] and r['renderer']=='mobile' and r['driver']=='vulkan' and 'llvmpipe' in r['adapter'].lower()
for k in ['fixture_not_world','synthetic_only','no_a151_bank','no_gpu_readback','no_screenshot','no_physical_android_claim','no_production_claim']:assert r[k]
m=r['material'];d=r['region'];assert m['maps']==2 and m['size']==[16,16] and m['mips']==4 and m['texture_count']==1 and m['asset_array_rids_valid']
assert d['regions']==1 and d['region_size']==128 and abs(d['native_cpu_height']-3.)<=1e-5 and d['native_cpu_control_base']==0 and not d['native_cpu_control_hole'] and d['collision_mode']==0 and d['hidden']
h=r['hidden'];v=r['visible'];b=r['restored'];assert v['draws']>h['draws'] and v['primitives']>h['primitives'] and h['draws']==b['draws'] and h['primitives']==b['primitives']
assert not list(p.rglob('*.png'))
print('T3D_MOBILE_SYNTHETIC_RENDER_SURVIVAL_VERIFY_PASS', {'hidden':h,'visible':v,'restored':b,'no_gpu_readback':True})

