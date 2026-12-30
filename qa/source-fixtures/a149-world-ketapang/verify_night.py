"""Day seam accepted; exact prior technical night proof, no night visual acceptance."""
import json,hashlib,zipfile,argparse,pathlib
P=pathlib.Path;sha=lambda b:hashlib.sha256(b).hexdigest()
N='a139-world-candidate-night/';S='a139-world-source-night/world-source-receipt.json'
PINS={S:'0f07e29dcb53f80c14905d4c9bb9f9a0ca14489bc4dde871e545d304555060b0',N+'world-source-receipt.json':'0f07e29dcb53f80c14905d4c9bb9f9a0ca14489bc4dde871e545d304555060b0',N+'binding.json':'7005cff7ab4c5dd85f33c4ec453ed885aefca1e548d801582eb32ade70c0fdba',N+'proof.json':'2d3bc07f462093549703191af2f0fab58ae2e4a8b79b9ce89b98cdabcbe08659',N+'state-candidate-installed.json':'7e184a4708ee96dda1174739185bbc806423253a2a9ccd82657f284fd4307938',N+'vehicle-lod-settle.json':'e222946fe321e4588d1f84fdc24d1cb895bc0f3f6432b1f84940ce5c9abf6976',N+'alternate-probe-on.png':'218209b1ba63514783658171155f2c3271272f65c9b6c7d15e819131a5768289',N+'physical-source.json':'89abc6b5b38b2df584eb6c7b576dbc162892611e3ccca8b475a3abe4014973f0'}
p=argparse.ArgumentParser();p.add_argument('--archive',type=P,required=True);p.add_argument('--out',type=P,required=True);a=p.parse_args()
assert sha(a.archive.read_bytes())=='17dfb07ad70748f8f4e0eb2a43942c32a6c917c8472157d3fd57f02c9711fcec'
day=json.loads((a.out/'accepted-terrain-receipt.json').read_text())
with zipfile.ZipFile(a.archive) as z:
 for n,h in PINS.items():assert sha(z.read(n))==h,n
 r=json.loads(z.read(N+'proof.json'));b=json.loads(z.read(N+'binding.json'));q=json.loads(z.read(S));st=json.loads(z.read(N+'state-candidate-installed.json'));lod=json.loads(z.read(N+'vehicle-lod-settle.json'))
 assert r['actual_world'] and r['scenario']=='night' and not r['visual_acceptance'] and not r['source_only']
 for f in ['geometry_preserved','physical_preserved','a55_preserved','camera_parity','source_material_restored','probe_mask_restored','probe_update_restored']:assert r[f]
 assert st['ok'] and all(st['flags'].values()) and not st['changed_fields'] and lod['ok'] and lod['exact_snapshot_stable'] and lod['exact_direct_rays_stable'] and lod['final']['broker_count']==0
 assert q['actual_world_source_mapping_complete'] and q['candidate_mapping_ready'] and q['actual_world'] and not q['unresolved_samplers'] and not q['unbound_samplers']
 assert b['scenario']=='night' and b['variant']=='r2' and b['world_source_receipt_sha256']==PINS[S] and b['world_source_contract_sha256']==q['contract_sha256']
 assert b['outputs']==json.loads((a.out/'accepted-binding.json').read_text())['outputs']
 c=r['candidate'];m=c['metrics'];assert c['ok'] and c['collision_disabled'] and m['expected_grid_points']==4237 and m['exterior_grid_points']==3745 and not m['false_positive'] and not m['false_negative']
 s=next(x for x in r['shots'] if x['tag']=='alternate-probe-on');assert s['size']==[1280,700] and s['msaa_3d']==0 and s['frames_observed']>=4
 for n,name in [(S,'prior-night-source.json'),(N+'proof.json','accepted-night-proof.json'),(N+'binding.json','accepted-night-binding.json')]: (a.out/name).write_bytes(z.read(n))
 day.update({'scenario':'night','visual_boundary_review_approved':False,'night_technical_mapping_verified':True,'approval_scope':'Day seam visually reviewed; night identical terrain output hashes plus prior native world technical proof; not independent night visual acceptance.','native_terrain_proof_sha256':PINS[N+'proof.json'],'binding_sha256':PINS[N+'binding.json'],'prior_source_receipt_sha256':PINS[S],'seam_evidence_sha256':PINS})
 (a.out/'accepted-night-terrain-receipt.json').write_text(json.dumps(day,indent=2)+'\n')
print('A149_R5_EXACT_NIGHT_TECHNICAL_MAPPING_READY')
