"""Exact immutable world-specific source and R1/R2 output binding; separate from runtime."""
import argparse,hashlib,json,pathlib,shutil
P=pathlib.Path
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def main(stage,source,variant,color_mode,output):
 stage=stage.resolve();source=source.resolve();r=json.loads(source.read_text())
 assert r['actual_world'] is True and r['fixture_not_world'] is False and stage.name.startswith(('a136-native','a139-world-native'))
 old=stage/'a139-pilot';r1=json.loads((old/'receipt.json').read_text())
 assert r1['world_source_receipt_sha256']==sha(source) and r1['world_source_contract_sha256']==r['contract_sha256'] and r1['candidate_not_equivalent'] is True
 assert r1['tile_world']==r['tile_world'] and r1['protected_a57_world_rect']==r['protected_a57_world_rect'] and r1['road_underlay_base_y_only'] and r1['actual_source_relief_strength']==r['relief_strength']
 assert r1['source_stage_sha256']==sha(stage/'source-stage-receipt.json')
 for rel,h in r1['source_raw_sha256'].items():assert sha(stage/rel)==h,rel
 for rel,h in r1['outputs'].items():assert sha(old/rel)==h,rel
 out=stage/'a139-world-pilot';assert not output.exists();out.mkdir(exist_ok=False)
 picks={n:old/n for n in ['height.rf','control.rf','grass-normal-roughness.png','earth-normal-roughness.png','road-normal-roughness.png','grass-albedo-height.png','earth-albedo-height.png','road-albedo-height.png']}
 if variant=='r2':
  r2dir=stage/'a139-pilot-r2';p=json.loads((r2dir/'receipt.json').read_text())
  assert p['candidate_not_equivalent'] is True and p['world_source_receipt_sha256']==sha(source) and p['r1_receipt_sha256']==sha(old/'receipt.json')
  assert p['r1_geometry_unchanged'] and p['r1_height_sha256']==sha(old/'height.rf') and p['r1_control_sha256']==sha(old/'control.rf') and p['blend_sharpness']==.12 and not p['macro_variation_enabled']
  for rel,h in p['source_raw_sha256'].items():assert sha(stage/rel)==h
  for rel,h in p['outputs'].items():assert sha(r2dir/rel)==h
  for n in ['grass-albedo-height.png','earth-albedo-height.png','road-albedo-height.png']:picks[n]=r2dir/n
  name={'source-dry':'color-dry.rgba','fixed-wet-witness':'color-wet.rgba'}[color_mode];picks[name]=r2dir/name
 else:assert color_mode=='r1-no-colormap'
 for n,p in picks.items():shutil.copy2(p,out/n);assert sha(p)==sha(out/n)
 binding={'world_source_receipt_sha256':sha(source),'world_source_contract_sha256':r['contract_sha256'],'variant':variant,'scenario':r['scenario'],'tile_world':r['tile_world'],'protected_a57_world_rect':r['protected_a57_world_rect'],'candidate_not_equivalent':True,'actual_source_relief_strength':r1['actual_source_relief_strength'],'road_underlay_base_y_only':True,'protected_underlap_policy':r1['protected_underlap_policy'],'expected_exterior_full_cells':r1['counts']['exterior_full_cells'],'source_raw_sha256':r1['source_raw_sha256'],'outputs':{'a139-world-pilot/'+n:sha(out/n) for n in picks},'color_mode':color_mode}
 output.write_text(json.dumps(binding,indent=2)+'\n');print('A139_WORLD_CANDIDATE_BOUND',variant,r['scenario'],color_mode)
if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('--stage',type=P,required=True);p.add_argument('--world-source-receipt',type=P,required=True);p.add_argument('--variant',choices=['r1','r2'],required=True);p.add_argument('--color-mode',choices=['r1-no-colormap','source-dry','fixed-wet-witness'],required=True);p.add_argument('--output',type=P,required=True);a=p.parse_args();main(a.stage,a.world_source_receipt,a.variant,a.color_mode,a.output)
