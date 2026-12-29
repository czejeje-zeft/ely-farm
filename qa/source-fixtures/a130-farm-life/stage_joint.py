"""Apply exact A130 Farm+Life overlay only to a fresh isolated A125 lean stage."""
from pathlib import Path
import argparse,hashlib,json,shutil,subprocess
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def git_blob(p):
    b=p.read_bytes();return hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()
def safe(root,rel):
    p=(root/rel).resolve();assert p.is_relative_to(root),rel;return p
def stage_joint(source,stage,overlay,receipt):
    source,stage,overlay,receipt=[p.resolve() for p in (source,stage,overlay,receipt)]
    assert source.is_dir() and stage.is_dir() and overlay.is_dir()
    assert source!=stage and not source.is_relative_to(stage) and not stage.is_relative_to(source)
    assert not receipt.is_relative_to(stage) and not receipt.is_relative_to(source)
    assert not (stage/'.godot').exists(),'fresh stage required'
    manifest=overlay/'overlay-manifest.json';m=json.loads(manifest.read_text())
    copies=list(stage.glob('a*-runtime-manifest.json'));assert len(copies)==1
    mp=copies[0];runtime=json.loads(mp.read_text())
    assert runtime['startup']==m['default_startup_unchanged'] and runtime['runtime_world']==m['default_runtime_world_unchanged']
    assert stage.name.startswith(mp.name.split('-')[0]+'-native')
    records=[]
    # Verify all raw committed source preimages and all copied overlay hashes
    # before replacing any stage file. New sources must not alias the original.
    for rel,x in m['sources'].items():
        assert rel.startswith('native/')
        path=rel[7:];src=safe(source,path);target=safe(stage,path);file=safe(overlay,rel)
        assert file.is_file() and sha(file)==x['final_sha256'],rel
        base=x['base_git_blob']
        if base:
            assert src.is_file() and git_blob(src)==base,(rel,'original git blob drift')
            if x.get('base_sha256'):assert sha(src)==x['base_sha256'],(rel,'original byte drift')
            if target.exists():assert git_blob(target)==base,(rel,'lean stage base drift')
            else:assert x['kind'] not in ('product','asset','data'),(rel,'runtime preimage missing')
        else:
            assert not src.exists(),(rel,'new path exists in original')
            assert not target.exists(),(rel,'new path exists in stage')
        records.append((file,target,rel,x))
    for rel in m['source_requirements_add']:
        p=safe(source.parent,rel);assert p.is_file() and git_blob(p)==m['source_requirement_git_blobs'][rel],rel
    for file,target,rel,x in records:
        target.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(file,target)
        assert sha(target)==x['final_sha256'],rel
    for key,add in [('scripts','runtime_scripts_add'),('scenes','runtime_scenes_add'),('qa_scripts','qa_scripts_add'),('qa_scenes','qa_scenes_add'),('assets','assets_add'),('data','data_add'),('source_requirements','source_requirements_add')]:
        runtime[key]=sorted(set(runtime[key])|set(m[add]))
    runtime['a130_isolated_farm_life_overlay']={'source_hashes':len(records),'default_unchanged':True,'native_mount_unload_enabled':False}
    mp.write_text(json.dumps(runtime),encoding='utf-8')
    # Preserve default entry and original source files, include only QA additions in this test stage.
    assert runtime['startup']==m['default_startup_unchanged'] and runtime['runtime_world']==m['default_runtime_world_unchanged']
    for _,_,rel,x in records:
        src=safe(source,rel[7:])
        if x['base_git_blob']:assert git_blob(src)==x['base_git_blob']
        else:assert not src.exists()
    out={'actual_stage_overlay_applied':True,'source_paths':len(records),'copied_bytes':sum(f.stat().st_size for f,_,_,_ in records),'assets':len(runtime['assets']),'default_startup_unchanged':True,'runtime_world_unchanged':True,'all_original_base_blobs_verified_untouched':True,'source_raw_glb_export_duplication_required':False}
    receipt.parent.mkdir(parents=True,exist_ok=True);receipt.write_text(json.dumps(out,indent=2)+'\n')
    print('A130_ISOLATED_OVERLAY_STAGE_EXACT_PASS',len(records),len(runtime['assets']))
if __name__=='__main__':
    p=argparse.ArgumentParser()
    for name in ('source','stage','overlay','receipt'):p.add_argument('--'+name,type=Path,required=True)
    a=p.parse_args();stage_joint(a.source,a.stage,a.overlay,a.receipt)
