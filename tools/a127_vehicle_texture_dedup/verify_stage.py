"""Verify full-stage actual imported 18 vehicle models, not source-only data."""
import argparse,json,hashlib,pathlib,re
def sha(b):return hashlib.sha256(b).hexdigest()
def normalized(v,records):
    if isinstance(v,dict):
        if 'data_sha256' in v and 'path' in v:
            records.append(v['path'])
            return {k:normalized(x,records) for k,x in v.items() if k!='path'}
        return {k:normalized(x,records) for k,x in v.items()}
    if isinstance(v,list):return [normalized(x,records) for x in v]
    return v
def verify(stage,actual,expected,output):
    p=json.loads(actual.read_text());ref=json.loads(expected.read_text())
    assert p['actual_imported_godot'] and p['unique_texture_resources']==48 and p['texture_images']==48
    rr={r['model']:r for r in ref['actual_final_lean_desktop_pack_runtime']['model_receipts']}
    assert set(p['models'])==set(rr)
    paths=set();slots=0
    for model,rows in p['models'].items():
        used=[];n=normalized(rows,used)
        digest=sha(json.dumps(n,sort_keys=True,separators=(',',':')).encode())
        assert digest==rr[model]['normalized_all_node_geometry_material_data_sha256'],(model,digest)
        assert len(used)==rr[model]['actual_texture_slot_uses']
        assert all(s.startswith('res://assets/generated/vehicle-texture-canonical-a127/') for s in used)
        paths.update(s[6:] for s in used);slots+=len(used)
    assert len(paths)==48 and slots==966
    platform={'s3tc':0,'etc2':0}
    for x in ref['canonical_receipts']:
        rel=x['path'];assert rel in paths
        src=stage/rel;cf=src.with_name(src.name+'.import').read_text()
        remap=dict(re.findall(r'(?m)^path\.(s3tc|etc2)="res://([^"]+)"',cf))
        assert set(remap)==set(platform),rel
        for k,path in remap.items():
            b=(stage/path).read_bytes();e=x['platform_streams'][k]
            assert len(b)==e['size'] and sha(b)==e['sha256'],(rel,k)
            platform[k]+=len(b)
    result={'actual_lean_stage_vehicle_asset_parity':True,'model_count':18,'unique_texture_resources':48,'texture_slot_uses':slots,'actual_model_data_hash_exact':True,'both_platform_compressed_payloads_exact':True,'compressed_bytes':platform,'physical_android':False}
    output.write_text(json.dumps(result,indent=2)+'\n')
    print('A127_FULL_LEAN_STAGE_ACTUAL_PARITY_PASS 18 48 966')
if __name__=='__main__':
    p=argparse.ArgumentParser()
    for k in ['stage','actual','expected','output']:p.add_argument('--'+k,type=pathlib.Path,required=True)
    a=p.parse_args();verify(a.stage,a.actual,a.expected,a.output)
