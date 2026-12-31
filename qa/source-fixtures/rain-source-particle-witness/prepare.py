"""Generate a bounded particle-only replay from the exact pinned GDScript source bodies.
No estate loading or copied asset geometry. --parse-only refuses native proof.
"""
import sys,re,json,struct,hashlib,math,pathlib,shutil
from pathlib import Path
here=Path(__file__).resolve().parent
repo=Path(sys.argv[1])
out=Path(sys.argv[2])
parse_only=(len(sys.argv)>3 and sys.argv[3]=='--parse-only')
pins=json.loads((here/'source_pins.json').read_text())
def git_blob(b):return hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()
data_path='native/assets/climate-s1/era5-rasau-jaya-2020-2024.le18'
sources={}
for p in pins['source_pins']:
    if parse_only and p['path']==data_path:
        continue
    b=(repo/p['path']).read_bytes()
    assert len(b)==p['size'] and git_blob(b)==p['git_blob'],p['path']
    if p['path']!=data_path:
        sources[p['path']]=b.decode('utf-8')
assert 'position+=Vector3(.5,.04,0.)' in sources['native/estate_homestead_a30.gd']
assert 'model.position=v(129,35)' in sources['native/estate_geometry.gd']
assert 'return Vector3(x-200.0,y,z-125.0)' in sources['native/estate_geometry.gd']
assert 'first_camera.fov=72' in sources['native/estate_player.gd']
assert 'w.climate_director.process_mode=Node.PROCESS_MODE_DISABLED' in sources['native/a151_grass_r5_runtime_qa.gd']
assert 'var target:=Vector3(-75.25,.116868,-77.75)' in sources['native/a151_grass_r5_runtime_qa.gd']
assert 'var eye:=target+Vector3(sqrt(float(distance*distance)-2.25),1.5,0.)' in sources['native/a151_grass_r5_runtime_qa.gd']
c=sources['native/climate_director.gd']
c30=sources['native/climate_director_a30.gd']
climate=sources['native/sim_historical_climate_s1.gd']
assert '"rain":clampf(1.0-exp(-rain_rate/2.5),0.0,1.0)' in climate
assert 'return Vector2(-sin(theta)*speed,cos(theta)*speed)' in climate
assert 'var rain_rate:float=float(ending.rain)' in climate
def function(source,name):
    m=re.search(r'^func '+name+r'\(',source,re.M)
    assert m,name
    n=re.search(r'^func ',source[m.end():],re.M)
    end=m.end()+n.start() if n else len(source)
    return source[m.start():end].rstrip()+'\n'
base_build=function(c,'build_rain')
base_apply=function(c,'apply_sample')
base_rain=base_apply[base_apply.index('\tif is_instance_valid(rain):'):]
assert base_rain.count('if is_instance_valid(rain):')==1
assert 'rain.emitting=rain_amount>.08' in base_rain and 'rain.global_position=subject.global_position+Vector3(0,7.8,0)' in base_rain
home_apply=function(c30,'apply_sample')
near_expr=next(x.split(';var near_home:bool=',1)[1] for x in home_apply.splitlines() if ';var near_home:bool=' in x)
assert near_expr=='subject.global_position.distance_to(home.global_position)<16.'
home_rain=home_apply[home_apply.index(' if is_instance_valid(rain):'):]
assert 'home.to_global(home.house.at(3.35,15.,6.55))' in home_rain
# Original A30 uses one-space per indent; convert only leading indentation to tabs.
home_rain='\n'.join('\t'*(len(x)-len(x.lstrip(' ')))+x.lstrip(' ') for x in home_rain.splitlines())+'\n'
house_at=function(sources['native/house_a15_builder.gd'],'at')
assert house_at.strip()=='func at(x:float,z:float,y:float=0)->Vector3:\n\treturn Vector3(x-7.5,y,z-9.0)'
house_at=''.join('\t'+x+'\n' for x in house_at.rstrip().splitlines())
generated='''extends Node3D
# Source excerpt replay. NO climate, home construction, sky, terrain or estate scene.
class HouseCoordinates:
\textends RefCounted
'''+house_at+'''class HomeCoordinates:
\textends Node3D
\tvar house:=HouseCoordinates.new()
var rain:CPUParticles3D
var quality:int=0
var subject:Node3D
var home:HomeCoordinates
func configure_coordinates(scene:Node3D,subject_position:Vector3,home_position:Vector3)->void:
\tsubject=Node3D.new()
\tscene.add_child(subject)
\tsubject.global_position=subject_position
\thome=HomeCoordinates.new()
\tscene.add_child(home)
\thome.global_position=home_position
'''+base_build+'''func stage_base_source(rain_amount:float,daylight:float)->void:
'''+base_rain+'''func stage_home_source(daylight:float)->void:
\tvar near_home:bool='''+near_expr+'\n'+home_rain
weather=dict(pins['historical'])
if parse_only:
    weather['source_data_verified']=False
else:
    b=(repo/data_path).read_bytes()
    schema=json.loads(sources['native/assets/climate-s1/era5-weather-schema.json'])
    assert schema['record_bytes']==18 and schema['struct_format']=='<h8H' and schema['rows']==43848
    assert hashlib.sha256(b).hexdigest()==weather['dataset_sha256']
    i=weather['source_index']
    a=struct.unpack_from('<h8H',b,i*18)
    bnext=struct.unpack_from('<h8H',b,(i+1)*18)
    rate=bnext[2]/10
    east=-math.sin(math.radians(a[5]))*(a[4]/100)
    south=math.cos(math.radians(a[5]))*(a[4]/100)
    assert a[0]/10==weather['expected_temperature_C'] and a[1]==weather['expected_RH'] and a[3]==weather['expected_cloud_pct']
    assert rate==weather['expected_rain_mm_hr'] and a[4]/100==weather['expected_wind_m_s'] and a[5]==weather['expected_wind_from_deg']
    assert bnext[6]/100==weather['expected_gust_m_s'] and bnext[7]==weather['expected_GHI'] and a[8]/10==weather['expected_pressure_hpa']
    rain=1-math.exp(-rate/2.5)
    assert abs(rain-weather['expected_rain_visual'])<1e-12 and abs(east-weather['expected_wind_to_east_mps'])<1e-6 and abs(south-weather['expected_wind_to_south_mps'])<1e-6
    weather.update(source_data_verified=True,current_row=list(a),ending_row=list(bnext),rain_mm_per_hr=rate,rain_amount=rain,wind_to_east_mps=east,wind_to_south_mps=south)
out.mkdir(parents=True,exist_ok=True)
(out/'out').mkdir(exist_ok=True)
for n in ['project.godot','witness.gd','score.py','source_pins.json']:shutil.copy2(here/n,out/n)
(out/'source_replay.gd').write_text(generated)
(out/'weather.json').write_text(json.dumps(weather,indent=2))
receipt={'source_only':True,'source_data_verified':weather['source_data_verified'],'source_excerpts_sha256':{k:hashlib.sha256(v.encode()).hexdigest() for k,v in [('build_rain',base_build),('base_rain',base_rain),('home_rain_whitespace_normalized',home_rain),('house_at_indent_normalized',house_at)]},'source_replay_sha256':hashlib.sha256(generated.encode()).hexdigest(),'pins_verified':len(pins['source_pins'])-(1 if parse_only else 0)}
assert receipt['source_replay_sha256']==pins['expected_source_replay_sha256'] and receipt['source_excerpts_sha256']==pins['expected_source_excerpts_sha256']
(out/'out/source-extraction-receipt.json').write_text(json.dumps(receipt,indent=2))
print('SOURCE_PARTICLE_EXCERPTS_EXACT',receipt)
