"""Verify/rebind the independently seam-accepted actual R5 evidence. No generated approval of new visuals."""
import argparse, hashlib, json, zipfile
from pathlib import Path
from io import BytesIO
from PIL import Image
P=Path
SHA='dea5554de972cdc05bea5f297d20c6febb5949ff'
ARTIFACT=18210358223
RUN=52677216224
ZIP_SHA='17dfb07ad70748f8f4e0eb2a43942c32a6c917c8472157d3fd57f02c9711fcec'
PREFIX='a139-world-candidate-daylight/'
FILES={
 'a139-world-source/world-source-receipt.json':'f3e6a25fb6fc76feb56a4e90b8e0e988cd7de5cfa8cad52c5b054bf8be6e587d',
 PREFIX+'world-source-receipt.json':'f3e6a25fb6fc76feb56a4e90b8e0e988cd7de5cfa8cad52c5b054bf8be6e587d',
 PREFIX+'binding.json':'de1d98fbe136dccf7af4377286ac41bf36a6a7e5253ff6126692e0d24c3b593d',
 PREFIX+'proof.json':'36c7715222b0f9e270e626588d05ae30caa3b3dfb7275e1131df7d4ccff3c95c',
 PREFIX+'seam-coverage.json':'05a0ebece3d88afcc1c8b1f2f7c9572697061f1640c635ca0da9a729e07a0735',
 PREFIX+'actual-world-roi-diagnostics.json':'9f5aa494b547aca385da9325e955aff34cbc4fdd9c3967a0203cc26eb698c70f',
 PREFIX+'actual-png-receipt.json':'128a9b92d50dc5d9493b06fa8d375eb90a44e6647f319ad1104f257e1382fca0',
 PREFIX+'alternate-probe-on.png':'45c9dda4b8dd8ed6fac896f2f0a4877dd527c995b7ad6f6985311dedf282dab8',
 PREFIX+'state-candidate-installed.json':'62e4d6a0649463fd19e37a1a5797913591387ea026438cdd9966e3747f5abddb',
 PREFIX+'vehicle-lod-settle.json':'663e3924be66823c55fdc054fec7fe132eb305336fd0df786cc9ee290c72c922',
 PREFIX+'physical-source.json':'e50cdf112a35d8e977c004eadf5b06c888e94747cd524d5f59c2d4d4bfb79e3e',
}
def sha(b):return hashlib.sha256(b).hexdigest()
def main(a):
    assert sha(a.archive.read_bytes())==ZIP_SHA
    if a.run:
      r=json.loads(a.run.read_bytes());assert r['id']==RUN and r['head_sha']==SHA and r['conclusion']=='success' and r['status']=='completed'
    if a.artifact:
      r=json.loads(a.artifact.read_bytes());assert r['id']==ARTIFACT and not r['expired'] and r['workflow_run']['id']==RUN and r['workflow_run']['head_sha']==SHA
    with zipfile.ZipFile(a.archive) as z:
      for n,v in FILES.items():assert sha(z.read(n))==v,n
      day=json.loads(z.read(PREFIX+'proof.json'));prior=json.loads(z.read('a139-world-source/world-source-receipt.json'));bind=json.loads(z.read(PREFIX+'binding.json'));seam=json.loads(z.read(PREFIX+'seam-coverage.json'));state=json.loads(z.read(PREFIX+'state-candidate-installed.json'));lod=json.loads(z.read(PREFIX+'vehicle-lod-settle.json'))
      assert day['actual_world'] and day['scenario']=='daylight' and not day['source_only'] and not day['visual_acceptance']
      for flag in ['geometry_preserved','physical_preserved','a55_preserved','camera_parity','source_material_restored','probe_mask_restored','probe_update_restored']:assert day[flag]
      assert prior['actual_world_source_mapping_complete'] and prior['candidate_mapping_ready'] and prior['actual_world'] and not prior['fixture_not_world'] and not prior['unresolved_samplers'] and not prior['unbound_samplers']
      assert bind['scenario']=='daylight' and bind['variant']=='r2' and bind['world_source_receipt_sha256']==FILES['a139-world-source/world-source-receipt.json']
      assert prior['contract_sha256']==bind['world_source_contract_sha256']
      c=day['candidate'];m=c['metrics']
      assert c['ok'] and c['collision_disabled'] and c['height_sha256']==bind['outputs']['a139-world-pilot/height.rf'] and c['control_sha256']==bind['outputs']['a139-world-pilot/control.rf']
      assert m['expected_grid_points']==4237 and m['exterior_grid_points']==3745 and not m['false_negative'] and not m['false_positive']
      assert seam['daylight_only_seam_visual_gate'] and seam['gray96_before']==88138 and seam['gray96_after']==0 and seam['seam_exact_roi_pixels']==0 and seam['seam_near2_roi_pixels']==0 and seam['fixed_mask_flatness']['alternate-probe-on']['flat_count']==1 and seam['fixed_mask_flatness']['alternate-probe-on']['largest4connected']==1
      assert state['ok'] and all(state['flags'].values()) and not state['changed_fields'] and lod['ok'] and lod['exact_snapshot_stable'] and lod['exact_direct_rays_stable'] and lod['final']['broker_count']==0
      assert state['after_snapshot']['fixtures']==45 and state['after_snapshot']['facade']['all_wall_surfaces_exact_material'] and state['after_snapshot']['lawn_root_count']==1677
      shot=next(x for x in day['shots'] if x['tag']=='alternate-probe-on')
      assert shot['size']==[1280,700] and shot['msaa_3d']==0 and shot['frames_observed']>=4
      im=Image.open(BytesIO(z.read(PREFIX+'alternate-probe-on.png')));assert list(im.size)==shot['size']
      a.out.mkdir(parents=True,exist_ok=True)
      for n,name in [('a139-world-source/world-source-receipt.json','prior-day-source.json'),(PREFIX+'binding.json','accepted-binding.json'),(PREFIX+'proof.json','accepted-proof.json'),(PREFIX+'seam-coverage.json','accepted-seam.json')]:
        (a.out/name).write_bytes(z.read(n))
      receipt={'source_ref':SHA,'scenario':'daylight','variant':'r2','actual_world_mapping_approved':True,'visual_boundary_review_approved':True,'approval_scope':'Independent R5 single actual SW daylight seam-only acceptance; no overall visual/Android/production acceptance. This reproduces an already-reviewed and hash-pinned artifact, not automatic visual approval.', 'accepted_run_id':RUN,'accepted_artifact_id':ARTIFACT,'accepted_archive_sha256':ZIP_SHA,'native_terrain_proof_sha256':FILES[PREFIX+'proof.json'],'binding_sha256':FILES[PREFIX+'binding.json'],'prior_source_receipt_sha256':FILES['a139-world-source/world-source-receipt.json'],'parent_script_sha256':'700fadc3e929b6654ecab0814034eb240c8e0174950f66ab8c813d15607e5216','adapter_script_sha256':'fbba53e761b95c116ca047e8ac7f38f2d7c4028a19371945fc7536b6bf57cce6','raster_size':shot['size'],'source_tile_visible_during_candidate':False,'seam_evidence_sha256':{n:v for n,v in FILES.items()}}
      (a.out/'accepted-terrain-receipt.json').write_text(json.dumps(receipt,indent=2)+'\n')
      print('A146_R5_EXACT_SEAM_ACCEPTED_REFERENCE_READY',SHA)
if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('--archive',type=P,required=True);p.add_argument('--out',type=P,required=True);p.add_argument('--run',type=P);p.add_argument('--artifact',type=P);main(p.parse_args())
