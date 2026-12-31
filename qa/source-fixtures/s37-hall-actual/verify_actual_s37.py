"""Strict provenance/restore verifier. No automatic photoreal approval."""
import json,pathlib as P,hashlib,sys
import numpy as np
from PIL import Image
stage,out=map(P.Path,sys.argv[1:])
q=json.loads((out/'proof.json').read_text())
receipt=json.loads((out/'stage-receipt.json').read_text())
assert receipt['stage_only'] and receipt['assets']==815 and receipt['canonical']==1347
ser=receipt['generated_serialization_scope']
assert ser['other_exact_count']==1344 and ser['literal_one_field_each'] and ser['actual_semantic_fingerprint']=='9f6e187144cd219942fec9c82715b04651c932856e4ff801c1f1c837b33b26a7'
assert ser['canonical_reload_sha']=='7ad4f1ad280a5ed17c8523adeb74ba2cfc668bd732a74fb3c3dca87af95c81ee' and ser['platform_attestation_sha']=='31946c158706d7d4e591105491023a8399965d565bd867467feb995d1c103f58'
assert set(ser['exception_paths'])=={'a136-runtime-manifest.json','assets/farm-import-attestation/combine-exact-a136.json','assets/machinery/combine-harvester-exact-a136.scn'}
assert set(ser['actual_differences']) in (set(),set(ser['exception_paths']))

pre=json.loads((out/'canonical-pre.json').read_text());post={n:hashlib.sha256((stage/n).read_bytes()).hexdigest() for n in pre};assert pre==post
assert pre['assets/machinery/combine-harvester-exact-a136.scn']==ser['live_scene_sha']
assert q['actual_native'] and q['stage_only'] and q['visual_acceptance_pending'] and not q['continuous_play_claimed']
assert q['base']=='2dec8ab1d2245c1d79e648ec31b449958afd55cb' and q['s32_source']=='caea63df72ff3ea9d209fa47c5d3415c21d728e6'
assert q['renderer'] in ('gl_compatibility','mobile')
o=q['owner'];assert len(o['holders'])==4 and o['exact_fixture_mesh_count']==3 and o['exact_source_count']==2
assert o['old_inside_plan_hall'] is False and o['target_inside_plan_hall'] is True
assert o['old_transform']!=o['target_transform']
views=q['views'];ids=[v['id'] for v in views];assert len(set(ids))==len(ids)
sites=['living','vestibule','bedroom-threshold']
expected_night=['night-'+s+'-baseline' for s in sites]
assert ids[:3]==expected_night
gate=q['baseline_gate'];passed=gate['passed']
baseline=q['views'][1]['coverage']
assert gate['pair_blocked']==baseline['pair_blocked'] and gate['all_direct_uncovered']==baseline['all_direct_uncovered']
assert gate['actual_baseline_owner_visible']==any(v['fixture_owner_unoccluded'] for v in views[:3])
assert passed==(baseline['pair_blocked']>=4 and baseline['all_direct_uncovered']>=3 and gate['actual_baseline_owner_visible'])
if not passed:
 assert len(views)==3 and q['status']=='baseline_only_no_defect_gate'
else:
 assert q['status']=='night_ab_restored_visual_review_pending'
 expected_night += ['night-'+s+'-'+v for v in ('candidate','restored') for s in sites]
 assert ids[:9]==expected_night and len(views) in (9,15)
 if len(views)==15:
  assert q['night_actual_coverage_improved']
  assert ids[9:]==[p+'-'+s+'-'+v for p,s in [('day','living'),('dusk','vestibule')] for v in ('baseline','candidate','restored')]
rows={v['id']:v for v in views}
pixels={}
for v in views:
 assert v['actual_native_staged_eye'] and v['size']==[1280,720]
 c=v['contract'];assert c['wall_total']==108 and c['gables']==4 and c['anchor_count']==51 and c['doors']==12 and c['collision_count']==246 and c['fault']==''
 assert c['white'][1]=='e9e1d6ff' and abs(c['white'][2]-.14)<1e-5 and abs(c['white'][3]-.91)<1e-5
 assert c['probe_count']==1 and v['light_ledger']['world_count']==100 and v['light_ledger']['config_sha']==o['config_sha']
 assert v['coverage']['floor_samples']==18 and len(v['coverage']['rows'])==18
 var=v['id'].rsplit('-',1)[1]; assert v['holder_transform']==(o['target_transform'] if var=='candidate' else o['old_transform'])
 p=out/(v['id']+'.png');pixels[v['id']]=np.asarray(Image.open(p).convert('RGB'),dtype=np.int16)
 assert pixels[v['id']].shape==(720,1280,3)
triplets=[]
for k,a in rows.items():
 if not k.endswith('-baseline') or k[:-8]+'candidate' not in rows:continue
 prefix=k[:-8];b=rows[prefix+'candidate'];r=rows[prefix+'restored']
 assert a['camera']==b['camera']==r['camera'] and a['contract']==b['contract']==r['contract']
 assert a['light_ledger']['other_source_transforms_sha']==b['light_ledger']['other_source_transforms_sha']==r['light_ledger']['other_source_transforms_sha']
 assert a['light_ledger']['state_sha']==r['light_ledger']['state_sha']
 assert a['light_ledger']['source_transform_sha']!=b['light_ledger']['source_transform_sha']
 assert a['coverage']==r['coverage']
 old=pixels[k];new=pixels[prefix+'candidate'];rest=pixels[prefix+'restored']
 d=np.abs(new-old);rr=np.abs(rest-old)
 # Restore visual drift only: no score claims candidate photoreal. Tiny animated
 # non-residence portions may vary. Reject substantial restoration mismatch.
 assert rr.mean()<1.0 and np.quantile(rr,.99)<18.0,(k,float(rr.mean()),float(np.quantile(rr,.99)))
 triplets.append({'site':prefix[:-1],'candidate_mean_absolute_rgb_delta':float(d.mean()),'candidate_p95_rgb_delta':float(np.quantile(d,.95)),'restored_mean_absolute_rgb_delta':float(rr.mean()),'restored_p99_rgb_delta':float(np.quantile(rr,.99)),'baseline_coverage':a['coverage']['any_a55_direct_clear'],'candidate_coverage':b['coverage']['any_a55_direct_clear'],'candidate_fixture_rects':b['fixture_rects'],'baseline_fixture_rects':a['fixture_rects'],'visual_review_pending':True})
(out/'canonical-after-native.json').write_text(json.dumps(post,indent=2)+'\n')
(out/'pixel-review.json').write_text(json.dumps({'status':q['status'],'renderer':q['renderer'],'raw_native_images':len(views),'triplets':triplets,'visual_acceptance_pending':True},indent=2)+'\n')
print('S37_EXACT_NATIVE_RESTORE_PROOF',q['status'],len(views),'VISUAL_REVIEW_PENDING')
