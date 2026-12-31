"""Bounded QA derivative. Reuse the previously verified edge128 preparation, but pin exact tracked detail geometry."""
from pathlib import Path
import sys,subprocess,shutil,hashlib,json,struct
here=Path(__file__).resolve().parent
stage,source,phase=Path(sys.argv[1]),Path(sys.argv[2]),sys.argv[3]
old=here.parent/'tree-a26-edge128'
subprocess.run([sys.executable,str(old/'prepare.py'),str(stage),str(source),phase],check=True)
if phase=='copy':
    detail=source/'island_tree_02-detail.glb'
    b=detail.read_bytes()
    assert len(b)==7453460
    assert hashlib.sha256(b).hexdigest()=='99679fdbabf20885c918060fca97f251a0d1e78f0d702c5fb811897422926b4d'
    manifest=(source/'manifest.json').read_bytes()
    assert hashlib.sha1(f'blob {len(manifest)}\0'.encode()+manifest).hexdigest()=='114908b1d22ddfd9829856fb8804b64461367b2f'
    src_rows={x['file']:x for x in json.loads(manifest)['files'] if x.get('asset')=='island_tree_02'}
    for mode,want in [('eco',1.025),('detail',1.0)]:
        m=src_rows[f'island_tree_02-{mode}.glb']
        assert m['license']=='CC0' and m['source']=='https://polyhaven.com/a/island_tree_02'
        assert next(x['leaf_scale'] for x in m['stats'] if x['material']=='island_tree_02_leaves')==want
    assert hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()=='925956c1a03e2de4e03a4529f4fdfd6fbbdbeb3c'
    def glb_receipt(raw):
        magic,ver,total,jslen,chunk=struct.unpack_from('<4sIIII',raw)
        assert (magic,ver,total,chunk)==(b'glTF',2,len(raw),0x4e4f534a)
        g=json.loads(raw[20:20+jslen])
        maps=sorted(x['uri'] for x in g['images'])
        def uri(tex):
            return g['images'][g['textures'][tex['index']]['source']]['uri'] if tex else None
        materials={}
        for m in g['materials']:
            p=m.get('pbrMetallicRoughness',{})
            materials[m.get('name','')]={
                'alpha_mode':m.get('alphaMode','OPAQUE'),'alpha_cutoff':m.get('alphaCutoff',.5),
                'double_sided':m.get('doubleSided',False),'base':uri(p.get('baseColorTexture')),
                'normal':uri(m.get('normalTexture')),'orm':uri(p.get('metallicRoughnessTexture')),
                'occlusion':uri(m.get('occlusionTexture')),
                'base_factor':p.get('baseColorFactor',[1,1,1,1]),'roughness_factor':p.get('roughnessFactor',1),'metallic_factor':p.get('metallicFactor',1)}
        assert len(materials)==len(g['materials'])
        by_material={}
        for mesh in g['meshes']:
            for prim in mesh['primitives']:
                assert prim.get('mode',4)==4
                n=g['accessors'][prim['indices']]['count']
                assert n%3==0
                name=g['materials'][prim['material']]['name']
                by_material[name]=by_material.get(name,0)+n//3
        alpha_tris=sum(n for name,n in by_material.items() if materials[name]['alpha_mode']=='MASK')
        return {'maps':maps,'materials':materials,'triangles_by_material':by_material,'triangles':sum(by_material.values()),'alpha_triangles':alpha_tris}
    eco=glb_receipt((source/'island_tree_02-eco.glb').read_bytes())
    full=glb_receipt(b)
    assert eco['triangles']==108520 and full['triangles']==150095
    assert eco['alpha_triangles']==51226 and full['alpha_triangles']==59562
    assert eco['maps']==full['maps'] and eco['materials']==full['materials'], 'different donor/material bindings; do not compare as geometry-only'
    assert all(abs(m['alpha_cutoff']-.34)<1e-5 for m in full['materials'].values() if m['alpha_mode']=='MASK')
    shutil.copy2(detail,stage/'fixture/assets'/detail.name)
    (stage/'detail-source-receipt.json').write_text(json.dumps({"detail_sha256":hashlib.sha256(b).hexdigest(),"detail_git_blob":"925956c1a03e2de4e03a4529f4fdfd6fbbdbeb3c","detail_bytes":len(b),"original_eco_expected_triangles":108520,"detail_expected_triangles":150095,"source_leaf_cards_eco":25613,"source_leaf_cards_detail":29781,"source_shadow_expected_triangles":30165,"inherited_eco_leaf_scale":1.025,"full_detail_leaf_scale":1.0,"source_manifest_blob":"114908b1d22ddfd9829856fb8804b64461367b2f","eco_glb":eco,"detail_glb":full},indent=2))
    shutil.copy2(here/'coverage.gd',stage/'fixture'/'coverage.gd')
    shutil.copy2(here/'score.py',stage/'score.py')
    (stage/'fixture/assets/island_tree_02-mid.glb').unlink()
