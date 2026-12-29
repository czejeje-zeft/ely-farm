"""A106 candidate-only lean source staging. Does NOT run Godot or exports."""
from pathlib import Path
import argparse,hashlib,json,re,shutil,subprocess,sys,importlib.util

def read_manifest(path):
    info=json.loads(path.read_text(encoding='utf-8'))
    paths=sorted(set(sum((info[k] for k in ('assets','scripts','shaders','data','scenes')),[])+[info['startup'],'project.godot','export_presets.cfg']))
    for rel in paths+info['qa_scenes']+info['qa_scripts']+info.get('qa_reference_data',[]):
        p=Path(rel)
        if p.is_absolute() or '..' in p.parts or '\\' in rel or ':' in rel:raise ValueError('Unsafe relative path: '+rel)
    return info,paths

def require_tracked(repo,info,paths):
    tracked=set(subprocess.check_output(['git','-C',str(repo),'ls-tree','-r','--name-only','HEAD'],text=True).splitlines())
    expected={'native/'+p for p in paths if not p.startswith('assets/generated/')}
    expected|={'native/'+p for p in info['generated_tracked_data']+info['qa_scenes']+info['qa_scripts']}
    expected|=set(info['source_requirements'])
    missing=sorted(expected-tracked)
    if missing:raise FileNotFoundError('Missing required committed sources: '+repr(missing))
    head=subprocess.check_output(['git','-C',str(repo),'rev-parse','HEAD'],text=True).strip()
    print('A106_TRACKED_SOURCE_PREFLIGHT_OK',head,len(expected))

def validate_src(src,info,paths):
    missing=[]
    for rel in paths+info['qa_scenes']+info['qa_scripts']+info.get('qa_reference_data',[]):
        p=(src/rel).resolve()
        if not p.is_relative_to(src) or not p.is_file():missing.append(rel)
    if missing:raise FileNotFoundError('Missing runtime/staging inputs: '+repr(missing))
    size=sum((src/rel).stat().st_size for rel in paths)
    print('A106_SOURCE_PREFLIGHT_OK',len(paths),'source_bytes',size)
    return size

def tune_generic(root):
    # Preserve exact A98 generic import rules for all unexceptional textures.
    n=0
    for p in root.rglob('*.import'):
        old=p.read_text(encoding='utf-8');s=old
        if 'importer="texture"' not in s:continue
        size_limit=2048
        # Preserve one exact approved terrain height atlas. Its non-square 2048x2081
        # source was resized by the generic cap, reproducing all 24 native garden
        # root deltas (site16 -1.27324 mm) to floating point precision.
        # No change to other texture size/compression policies or root tolerance.
        if p.relative_to(root).as_posix()=='assets/generated/ground-a59/arm-height.png.import':
            source=p.with_suffix('')
            assert source.is_file() and hashlib.sha256(source.read_bytes()).hexdigest()=='ff150c0613bed6ec3671101e6c00fc13171f1636082c43c2aaeefdd37f142e2d'
            size_limit=0
        if 'animals-a21' in p.parts:
            if '-lod2' in p.name:size_limit=512
            elif '-lod1' in p.name:size_limit=1024
        s=re.sub(r'(?m)^process/size_limit=\d+', 'process/size_limit='+str(size_limit),s)
        if p.name.lower().endswith('.hdr.import') or 'displacement' in p.name.lower() or p.name.lower()=='arm-height.png.import':
            s=re.sub(r'(?m)^compress/mode=\d+', 'compress/mode=0',s)
        else:
            s=re.sub(r'(?m)^compress/mode=\d+', 'compress/mode=2',s)
            s=re.sub(r'(?m)^compress/high_quality=.*$', 'compress/high_quality=false',s)
            s=re.sub(r'(?m)^detect_3d/compress_to=\d+', 'detect_3d/compress_to=0',s)
            s=re.sub(r'(?m)^mipmaps/generate=.*$', 'mipmaps/generate=true',s)
        if s!=old:p.write_text(s,encoding='utf-8');n+=1
    print('A106_GENERIC_A98_TEXTURE_IMPORTS_TUNED',n)

def narrow_policy(repo,dst,allow_missing=False,verify=False):
    # Mandatory A106+ exact approved A103 policy after generic tuning.
    path=repo/'tools/stage_house_mips_a103.py'
    spec=importlib.util.spec_from_file_location('a103_policy',path)
    mod=importlib.util.module_from_spec(spec);spec.loader.exec_module(mod)
    values=mod.tune(dst,manifest=repo/'assets/source-house-a15/materials/manifest.json',apply=not verify,allow_missing_imports=allow_missing,verify=verify)
    print('A106_NARROW_HOUSE_MIPS_POLICY',json.dumps(values))

def replace_once(text,old,new):
    if text.count(old)!=1:raise ValueError('Unexpected original text occurrence: '+old)
    return text.replace(old,new)

def select_startup_scene(text,startup):
    # An editor default is allowed to advance; a manifest explicitly selects
    # its version for isolated historical/release QA. Never silently invent an entry.
    if not re.fullmatch(r"[A-Za-z0-9_/-]+\.tscn",startup) or Path(startup).is_absolute():
        raise ValueError("Invalid manifest startup scene: "+startup)
    application=re.search(r'(?ms)^\[application\][ \t]*\n(.*?)(?=^\[|\Z)',text)
    if not application:
        raise ValueError("Missing [application] section")
    body=application.group(1)
    pattern=r'(?m)^run/main_scene="res://[A-Za-z0-9_/-]+\.tscn"[ \t]*$'
    new,n=re.subn(pattern,lambda _: 'run/main_scene="res://'+startup+'"',body)
    if n!=1 or len(re.findall(r'(?m)^run/main_scene\s*=',text))!=1:
        raise ValueError("Expected exactly one valid application main scene")
    return text[:application.start(1)]+new+text[application.end(1):]

def main():
    arg=argparse.ArgumentParser()
    arg.add_argument('--source',type=Path,default=Path('native'))
    arg.add_argument('--target',type=Path)
    arg.add_argument('--manifest',type=Path,default=Path(__file__).with_name('a106-lean-resource-manifest.json'))
    flags=arg.add_mutually_exclusive_group()
    flags.add_argument('--tracked-preflight',action='store_true')
    flags.add_argument('--check-only',action='store_true')
    flags.add_argument('--tune-imports',action='store_true')
    flags.add_argument('--verify-import-policy',action='store_true')
    a=arg.parse_args();src=a.source.resolve();repo=src.parent
    info,paths=read_manifest(a.manifest)
    identity=info["build_identity"];tag=identity["tag"];label=identity["label"]
    assert re.fullmatch(r"a[0-9]+",tag) and label==tag.upper()
    if a.tracked_preflight or a.check_only:
        require_tracked(repo,info,paths)
        if a.check_only:validate_src(src,info,paths)
        return
    if a.target is None:arg.error('--target required for staging/tuning')
    dst=a.target.resolve()
    if not dst.name.startswith(tag+'-native') or src==dst or dst.is_relative_to(src) or src.is_relative_to(dst):raise ValueError('Fresh isolated a106-native* target required')
    if a.tune_imports or a.verify_import_policy:
        assert (dst/'project.godot').is_file() and (dst/(tag+'-runtime-manifest.json')).is_file(),'Not an A106 stage'
        if a.verify_import_policy:
            narrow_policy(repo,dst,verify=True);return
        tune_generic(dst)
        narrow_policy(repo,dst)
        return
    require_tracked(repo,info,paths);size=validate_src(src,info,paths)
    if dst.exists():raise FileExistsError('Use a fresh isolated destination')
    for rel in paths:
        x=(src/rel).resolve();y=(dst/rel).resolve()
        assert x.is_relative_to(src) and y.is_relative_to(dst) and x.is_file(),rel
        y.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(x,y)
        for suffix in ('.import','.uid'):
            meta=Path(str(x)+suffix)
            if meta.is_file():shutil.copy2(meta,Path(str(y)+suffix))
    path=dst/'project.godot';s=path.read_text(encoding='utf-8')
    s=select_startup_scene(s,info['startup'])
    assert s.count('run/main_scene="res://'+info['startup']+'"')==1 and (dst/info['startup']).is_file(), 'Staged main scene mismatch'
    s=re.sub(r'(?m)^config/name=.*$', 'config/name="'+identity['application_name']+' (Test)"',s);path.write_text(s,encoding='utf-8')
    path=dst/'export_presets.cfg';s=path.read_text(encoding='utf-8')
    s,n=re.subn(r'(?m)^include_filter=.*$', 'include_filter="*.json,*.bin,*.le18,*.txt"',s);assert n==2
    excluded=['lean_check_'+tag+'.gd',tag+'-runtime-manifest.json']+info['qa_scripts']+info['qa_scenes']
    s,n=re.subn(r'(?m)^exclude_filter=.*$', 'exclude_filter="'+','.join(excluded)+'"',s);assert n==2
    s=replace_once(s,'package/unique_name="com.elyfarm.game"','package/unique_name="'+identity['package_id']+'"')
    s=replace_once(s,'package/name="Ely Farm"','package/name="'+identity['application_name']+'"')
    s=replace_once(s,'version/code=3','version/code='+str(identity['version_code']))
    s=replace_once(s,'version/name="0.3.0"','version/name="'+identity['version_name']+'"')
    path.write_text(s,encoding='utf-8')
    (dst/(tag+'-runtime-manifest.json')).write_text(json.dumps(info),encoding='utf-8')
    (dst/('lean_check_'+tag+'.gd')).write_text('''extends SceneTree
func _initialize()->void:
 var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://a106-runtime-manifest.json"))
 var count:int=0
 for entry in data.assets:
  var path:String="res://"+entry
  assert(ResourceLoader.exists(path),"Resource missing: "+path)
  var r:=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)
  assert(r!=null,"Resource load failed: "+path);count+=1
 for entry in data.data:assert(FileAccess.file_exists("res://"+entry),"Data missing: "+entry)
 for entries in [data.scripts,data.scenes,data.shaders]:
  for entry in entries:assert(ResourceLoader.exists("res://"+entry),"Runtime code missing: "+entry)
 assert(load("res://"+data.startup)!=null,"A106 startup scene failed")
 if data.has("runtime_world"):
  var world:=load("res://"+str(data.runtime_world)) as PackedScene;assert(world!=null,"Actual runtime world failed to load")
  var state:=world.get_state();var script:Variant=null
  for i in range(state.get_node_property_count(0)):
   if state.get_node_property_name(0,i)==&"script":script=state.get_node_property_value(0,i)
  assert(script is Script and script.can_instantiate(),"Actual runtime world root script cannot instantiate")
  print("A106_RUNTIME_ROOT_SCRIPT_VALID ",data.runtime_world)
 print("A106_LEAN_RESOURCES_OK ",count);quit()
'''.replace('a106',tag).replace('A106',label),encoding='utf-8')
    tune_generic(dst)
    narrow_policy(repo,dst,allow_missing=True)
    print(label+'_LEAN_COPY_READY',len(paths),'source_bytes',size,dst)
if __name__=='__main__':main()
