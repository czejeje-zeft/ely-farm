"""Stage only the files proven by the actual rendered A62 native route."""
from pathlib import Path
import argparse,json,re,shutil
parser=argparse.ArgumentParser();parser.add_argument('--source',type=Path,default=Path('native'));parser.add_argument('--target',type=Path,required=True);parser.add_argument('--tune-imports',action='store_true');args=parser.parse_args();src=args.source.resolve();dst=args.target.resolve();assert dst.name.startswith('a62-native') and dst!=src

def tune(root):
 n=0
 for p in root.rglob('*.import'):
  old=p.read_text(encoding='utf-8');s=old
  if 'importer="texture"' not in s:continue
  size_limit=2048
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
 print('A62_TEXTURE_IMPORTS_TUNED',n)
if args.tune_imports:
 assert (dst/'project.godot').exists();tune(dst);raise SystemExit(0)
assert not dst.exists(), 'Use a fresh isolated destination'
info=json.loads((Path(__file__).parent/'a62-lean-resource-manifest.json').read_text(encoding='utf-8'));paths=sorted(set(info['assets']+info['scripts']+info['shaders']+info['data']+info['scenes']+[info['startup'],'project.godot','export_presets.cfg']))
for path in paths:
 a=(src/path).resolve();b=(dst/path).resolve();assert a.is_relative_to(src) and b.is_relative_to(dst) and a.is_file(),path;b.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(a,b)
 for suffix in ('.import','.uid'):
  meta=Path(str(a)+suffix)
  if meta.is_file():shutil.copy2(meta,Path(str(b)+suffix))
p=dst/'project.godot';s=p.read_text(encoding='utf-8');s=s.replace('run/main_scene="res://menu.tscn"','run/main_scene="res://menu_a62.tscn"');s=re.sub(r'(?m)^config/name=.*$', 'config/name="Ely Farm Estate A62 (Test)"',s);p.write_text(s,encoding='utf-8')
p=dst/'export_presets.cfg';s=p.read_text(encoding='utf-8');s=re.sub(r'(?m)^exclude_filter=.*$', 'exclude_filter="lean_check_a62.gd,a62-runtime-manifest.json"',s);s=s.replace('package/unique_name="com.elyfarm.game"','package/unique_name="id.elyfarm.estate.a62"').replace('package/name="Ely Farm"','package/name="Ely Farm Estate A62"').replace('version/code=3','version/code=62').replace('version/name="0.3.0"','version/name="0.62.0-test"');p.write_text(s,encoding='utf-8')
p=dst/'menu_a62.gd';s=p.read_text(encoding='utf-8');s=s.replace('GameState.quality=clampi(int(data.get("quality",0)),0,2)','GameState.quality=0').replace('option.select(GameState.quality);','option.select(0);option.disabled=true;').replace('Eco | mobile / old laptop','Eco | verified desktop test');p.write_text(s,encoding='utf-8')
p=dst/'estate_a30.gd';s=p.read_text(encoding='utf-8');s=s.replace('ui_button(box,"Save estate",','quality_button.disabled=true;ui_button(box,"Save estate",');p.write_text(s,encoding='utf-8')
(dst/'a62-runtime-manifest.json').write_text(json.dumps(info),encoding='utf-8')
(dst/'lean_check_a62.gd').write_text("""extends SceneTree
func _initialize()->void:
 var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://a62-runtime-manifest.json"));var ok:int=0
 for entry in data.assets:
  var path:String="res://"+entry;assert(ResourceLoader.exists(path),"Resource missing: "+path)
  var r:=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE);assert(r!=null,"Resource load failed: "+path);ok+=1
 for entry in data.data:assert(FileAccess.file_exists("res://"+entry),"Data missing: "+entry)
 print("A62_LEAN_RESOURCES_OK ",ok);quit()
""",encoding='utf-8')
tune(dst);print('A62_LEAN_COPY_READY' ,len(paths),'source MB',round(sum((dst/x).stat().st_size for x in paths)/1e6,2),dst)
