"""Verify actual crop models and compressed texture payloads in lean stage."""
import argparse, hashlib,json,pathlib,re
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
    assert p['actual_imported_godot'] and p['unique_texture_resources']==4 and p['texture_images']==4
    rr={r['model']:r for r in ref['actual_model_receipts']}
    assert set(p['models'])==set(rr)
    paths=set();slots=0
    for model,rows in p['models'].items():
        used=[];n=normalized(rows,used)
        digest=sha(json.dumps(n,sort_keys=True).encode())
        assert digest==rr[model]['normalized_all_node_geometry_material_sha'],(model,digest)
        assert len(used)==rr[model]['texture_slots']
        assert all(s.startswith('res://assets/generated/crop-texture-canonical-a128/') for s in used)
        paths.update(s[6:] for s in used);slots+=len(used)
    assert len(paths)==4 and slots==12
    platform={'s3tc':0,'etc2':0};seen=set()
    for x in ref['actual_both_platform_ctex_receipts']:
        rel=x['candidate']
        if rel in seen:continue
        seen.add(rel)
        src=stage/rel;cf=src.with_name(src.name+'.import').read_text()
        remap=dict(re.findall(r'(?m)^path\.(s3tc|etc2)="res://([^"]+)"',cf))
        assert set(remap)==set(platform),rel
        for k,path in remap.items():
            b=(stage/path).read_bytes();e=x['actual_both_platform_streams'][k]
            assert len(b)==e['bytes'] and sha(b)==e['sha256'],(rel,k)
            platform[k]+=len(b)
    assert len(seen)==5 and paths<=seen
    result={'actual_lean_stage_crop_asset_parity':True,'model_count':9,'unique_texture_resources':4,'texture_slot_uses':slots,'actual_model_data_hash_exact':True,'both_platform_compressed_payloads_exact':True,'compressed_bytes':platform,'physical_android':False}
    output.write_text(json.dumps(result,indent=2)+'\n')
    print('A128_FULL_LEAN_STAGE_ACTUAL_PARITY_PASS 9 4 12')
if __name__=='__main__':
    p=argparse.ArgumentParser()
    for k in ['stage','actual','expected','output']:p.add_argument('--'+k,type=pathlib.Path,required=True)
    a=p.parse_args();verify(a.stage,a.actual,a.expected,a.output)
