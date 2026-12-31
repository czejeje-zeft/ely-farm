#!/usr/bin/env python3
"""Fail closed on unverified eye owner, continuity or source contact. Requires real native movie."""
import argparse,json,pathlib,subprocess
from PIL import Image
p=argparse.ArgumentParser();p.add_argument('out',type=pathlib.Path);p.add_argument('--movie',required=True,type=pathlib.Path);a=p.parse_args()
r=json.loads((a.out/'r32-native-route.json').read_text())
assert r['same_colliders'] and r['original_restored'] and not r['production_install'] and not r['visual_acceptance']
m=r['native_matched_receipts'];assert len(m)==2 and {x['mode'] for x in m}=={'close','medium'}
for q in m:
 assert q['clock_unchanged'] and q['source_state_exact'] and q['same_weighted_sole'] and q['sole_witness']['actual_native_ray_hits']>100 and q['blink_pixel_gate']['ok']
 if q['mode']=='close':assert q['gaze_pixel_gate']['ok']
 assert len(q['files'])==5
 for n in q['files']:
  with Image.open(a.out/n) as im:assert im.size==(1280,720);im.verify()
owner=json.loads((a.out/'r32-face-owner-proof.json').read_text());assert len(owner)==2 and owner==r['native_face_owner_receipts']
for q in owner:
 assert q['ok'] and q['ancestor_visible'] and q['candidate_visible'] and q['mesh_visible'] and q['clock_exact']
 assert q['head_projection']['ok'] and q['head_projection']['source_weighted_head_vertices']==1079 and q['head_projection']['head_rays']==8
 assert all(v>=max(40,__import__('math').ceil(.10*n)) for v,n in zip(q['native_face_owner_counts'],q['native_face_tested_counts']))
 for n in q['files']:
  with Image.open(a.out/n) as im:assert im.size==(1280,720);im.verify()
 site=json.loads((a.out/('r32-prior-site-'+q['mode']+'.json')).read_text())
 assert site['ok'] and site['motor_delta_m']<=.08 and site['camera_delta_m']<=.10 and abs(site['travel_m']-site['prior_travel_m'])<=.08 and abs(site['phase_s']-site['prior_phase_s'])<=.065
rows=r['frames'];ticks=r['ocular_ticks'];assert len(ticks)>=240 and len(rows)>=220
assert r['actual_camera_swept_checks']>=len(rows)
assert all(t['unrelated_exact'] and 0<=t['blink']<=1 and 0<=t['down']<=.110001 for t in ticks)
assert all(q['collider_exact'] and q['source_unchanged'] and q['unrelated_morphs_exact'] for q in rows)
assert all(y['clock_ms']>=x['clock_ms'] for x,y in zip(rows,rows[1:]))
assert all(y['physics_frame']==x['physics_frame']+1 and abs(y['elapsed_s']-x['elapsed_s']-1/60)<.000001 for x,y in zip(ticks,ticks[1:]))
events=[];cur=[]
for t in ticks:
 if t['blink']>.00001:cur.append(t)
 elif cur:
  events.append(cur);cur=[]
assert len(events)==2
peak_modes=set()
for e in events:
 assert 10<=len(e)<=16 and max(x['blink'] for x in e)>=.9999
 peak=max(e,key=lambda t:t['blink'])
 witnesses=[x for x in rows if abs(x['physics_frame']-peak['physics_frame'])<=1 and x['actual_walk']]
 assert witnesses,peak
 peak_modes.add(witnesses[0]['mode'])
assert peak_modes=={'close','medium'},peak_modes
assert len(r['intervals'])==3 and all(x['endpoint_error_m']<.48 and x['walk_m']>.5 and x['movie_frame_end']>x['movie_frame_begin'] for x in r['intervals'])
assert a.movie.is_file() and a.movie.stat().st_size>100000
f=json.loads(subprocess.check_output(['ffprobe','-v','error','-select_streams','v:0','-show_streams','-of','json',str(a.movie)]))['streams'][0]
assert f['width']==1280 and f['height']==720 and f['avg_frame_rate']=='60/1'
assert int(f.get('nb_frames',0))>=r['intervals'][-1]['movie_frame_end']-r['intervals'][0]['movie_frame_begin']
print(json.dumps({"two_full_actual_walk_blinks":True,"matched_native_owner_pixel_gates":True,"original_contact_and_identity_unchanged":True,"native_movie_60fps_1280x720":True,"visual_acceptance":False,"manual_normal_speed_review_required":True}))
