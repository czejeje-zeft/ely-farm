#!/usr/bin/env python3
"""Independent fail-closed preflight acceptance. No production promotion."""
import pathlib,json,sys
p=pathlib.Path(sys.argv[1])
d=json.loads((p/'r31-phase-preflight.json').read_text())
b=json.loads((p/'r31-bridge-preflight.json').read_text())
h=json.loads((p/'r31-hold-for-review.json').read_text())
assert len(d)==2 and len(b)==4
assert {x['trial'] for x in d}=={1,2}
assert {x['label'] for x in b}=={'walk-to-turn','turn-to-walk'}
assert all(len(x['ticks'])==13 for x in b)
assert abs(d[0]['measured_last_walk_phase_s']-d[1]['measured_last_walk_phase_s'])>=.2
assert all(x['walk_distance_m']>=1.4 for x in d)
assert d[1]['clock_ms']>d[0]['clock_ms']
assert all(not h[k] for k in ('continuous_motion_verified','visual_acceptance','production_install'))
mechanical=all(all(t['contact']['ok'] and t['contact']['hits']>=150 and t['contact']['max_pen_m']<=.001 and t['contact']['max_sustained_anchor_drift_m']<=.005 and t['contact']['normal_y_min']>=.98 and sum(t['contact']['support'])>0 for t in x['ticks']) for x in b)
assert mechanical==all(x['pass'] for x in b)
passed=mechanical and all(x['resume_route_clear'] and x['camera_fit_pass'] and x['native_owner_probes']==5 and x['same_colliders'] and x['pass'] for x in d)
assert passed==h['preflight_pass']
if passed:
 from PIL import Image
 rows=json.loads((p/'r31-owner-witness.json').read_text())
 assert len(rows)==10
 assert len({x['file'] for x in rows})==10
 assert {(x['trial'],x['label']) for x in rows}=={(t,l) for t in (1,2) for l in ('gait','bridge-mid','turn-000','turn-070','turn-140')}
 for x in rows:
  c=x['check']; assert c['ok'] and c['changed_stable_sample_count']>=1200 and min(c['changed_upper_mid_lower_samples'])>=200 and c['clock_unchanged_while_paused']
  assert x['actual_skinned_vertices']>=5000
  with Image.open(p/x['file']) as im:
   assert im.size==(1280,720)
   im.verify()

print(json.dumps({'R31_preflight_pass':passed,'new_motion_verified':False,'stage_only':True,'two_real_stop_phases':True,'physical_bridge_gate':mechanical},indent=2))
sys.exit(0 if passed else 1)
