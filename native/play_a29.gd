extends "res://play_a28.gd"
# A29 integrated only after independent source specimen: rain accumulation,
# source PBR surface response, actual planar reflection and persisted moisture.
const POOLS:Array=[Vector4(4.84,13.35,.48,.30),Vector4(2.30,16.65,.52,.29),Vector4(5.40,19.85,.60,.34),Vector4(5.60,23.65,.42,.25)]
var ground_wet:ShaderMaterial
var moisture:=SurfaceMoistureA29.new()
var reflection:PlanarReflectionA29
var water_materials:Array[ShaderMaterial]=[]
var puddles:Array[MeshInstance3D]=[]
var stone_materials:Dictionary={}
var wet_accum:float=0.
var rainfall_tested:bool=false
var moisture_evidence:Dictionary={}
func candidate_id()->String:
 return "a29"
func bed_mask(p:Vector2)->float:
 var x:float=super.bed_mask(p)
 for q:Vector4 in POOLS:x=maxf(x,1.-smoothstep(.87,1.23,((p-Vector2(q.x,q.y))/Vector2(q.z+.28,q.w+.28)).length()))
 return x
func terrain()->void:
 ground_wet=ShaderMaterial.new();ground_wet.shader=load("res://courtyard_a29_ground.gdshader")
 for pair in [["lawn_color",A22+"Grass001-color.jpg"],["lawn_normal",A22+"Grass001-normalgl.jpg"],["grass_color",A22+"Grass004-color.jpg"],["grass_normal",A22+"Grass004-normalgl.jpg"],["soil_color","res://assets/generated/courtyard-ground/Ground037/diffuse.jpg"],["soil_normal","res://assets/generated/courtyard-ground/Ground037/nor_gl.jpg"]]:ground_wet.set_shader_parameter(pair[0],load(pair[1]))
 ground_wet.set_shader_parameter("beds",PackedVector4Array(BEDS+NEW_BEDS));ground_wet.set_shader_parameter("water_depressions",PackedVector4Array(POOLS));var body:=house.body_box(garden,Vector3(90.,.10,90.),Vector3(0,-.05,0),ground_wet)
 for n in body.find_children("*","MeshInstance3D",true,false):n.layers=PlanarReflectionA29.GROUND_LAYER
func stepping_stones()->void:
 super.stepping_stones()
 if not rendered:return
 # Duplicate only real exposed slate material, never shared sheltered interior.
 for holder in garden.get_children():
  if not holder is Node3D:continue
  var match_stone:bool=false
  for site:Vector3 in stone_positions:
   if holder.position.distance_to(site)<.01:match_stone=true;break
  if not match_stone:continue
  for n in holder.find_children("*","MeshInstance3D",true,false):
   for i in range(n.mesh.get_surface_count()):
    var src:=n.mesh.surface_get_material(i) as StandardMaterial3D
    if src:
     var m:=src.duplicate() as StandardMaterial3D;n.set_surface_override_material(i,m);stone_materials[m]={"color":m.albedo_color,"rough":m.roughness,"specular":m.metallic_specular}
func lawn()->void:
 super.lawn()
 for n in garden.find_children("*","MultiMeshInstance3D",true,false):n.layers=PlanarReflectionA29.GROUND_LAYER
func _ready()->void:
 super._ready()
 weather.rain_alpha_scale=.58
 for region in weather.rain_regions:
  (region.mesh as QuadMesh).size=Vector2(.0055,.22);region.direction=Vector3(.18,-1.,.04)
 if rendered:
  var size:=get_viewport().get_visible_rect().size;var w:int=512 if high else 352;reflection=PlanarReflectionA29.new();add_child(reflection);reflection.setup(get_viewport().get_camera_3d(),.012,Vector2i(w,roundi(float(w)*size.y/size.x)));reflection.interval=.12 if high else .25;reflection.active=false
  for q:Vector4 in POOLS:
   assert(q.y>12.0 and absf(q.x-path_x(q.y))>q.z+.45,"puddle outside primary slate route")
   var n:=MeshInstance3D.new();var mesh:=PlaneMesh.new();mesh.size=Vector2(q.z*2.,q.w*2.);n.mesh=mesh;n.position=house.at(q.x,q.y,.012);n.layers=PlanarReflectionA29.WATER_LAYER;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;var m:=ShaderMaterial.new();m.shader=load("res://planar_puddle_a29.gdshader");m.set_shader_parameter("reflected_view",reflection.texture());n.material_override=m;garden.add_child(n);n.hide();puddles.append(n);water_materials.append(m)
 apply_wet()
func apply_wet()->void:
 if ground_wet:ground_wet.set_shader_parameter("surface_wetness",moisture.saturation)
 if grass_field:
  for k in grass_field.batches:
   var m:=grass_field.batches[k].mesh.surface_get_material(0) as ShaderMaterial
   if m:m.set_shader_parameter("surface_wetness",moisture.saturation)
 for m:StandardMaterial3D in stone_materials:
  var dry:Dictionary=stone_materials[m];m.albedo_color=(dry.color as Color).lerp((dry.color as Color)*Color(.69,.68,.66,1.),moisture.saturation);m.roughness=lerpf(dry.rough,maxf(.48,dry.rough*.70),moisture.saturation);m.metallic_specular=lerpf(dry.specular,.32,moisture.saturation)
 for i in range(puddles.size()):water_materials[i].set_shader_parameter("wetness",moisture.ponding);puddles[i].visible=moisture.ponding>.25
 if reflection:
  reflection.source_camera=get_viewport().get_camera_3d();reflection.active=moisture.ponding>.25 and played_near_pool()
func played_near_pool()->bool:
 if not player:return false
 for q:Vector4 in POOLS:
  if player.global_position.distance_to(house.at(q.x,q.y,.012))<9.:return true
 return false
func _process(dt:float)->void:
 super._process(dt)
 if not is_instance_valid(weather):return
 if weather.clock.running:
  moisture.advance(minf(dt,1.)*WorldClimate.GAME_MINUTES_PER_SECOND,float(weather.last_sample.get("rain",0.)))
 wet_accum+=dt
 if wet_accum>.20:wet_accum=0.;apply_wet()
 if reflection and reflection.active:reflection.source_camera=get_viewport().get_camera_3d()
func begin(resume:bool)->void:
 if not resume:moisture=SurfaceMoistureA29.new()
 super.begin(resume);apply_wet()
func state()->Dictionary:
 var d:=super.state();d["surface_moisture"]=moisture.state();return d
func load_game()->bool:
 var d:=read_save();var restored:=SurfaceMoistureA29.new()
 if not restored.restore(d.get("surface_moisture",{})):return false
 if not super.load_game():return false
 moisture=restored;apply_wet();moisture_evidence["restored"]=moisture.state();return true
func capture(name:String)->void:
 # QA uses explicit elapsed simulated rain to exercise state, not claimed spontaneous weather.
 if name=="04-rain-through-window" and qa and not rainfall_tested:
  rainfall_tested=true;var start:=weather.clock.absolute_minute
  for i in range(24):weather.clock.advance_minutes(1.);moisture.advance(1.,float(weather.clock.sample().rain))
  weather.apply_sample();apply_wet();assert(moisture.saturation>.95 and moisture.ponding>.72,"actual 24 simulated wet minutes");moisture_evidence["rain_elapsed_minutes"]=weather.clock.absolute_minute-start;moisture_evidence["rain_saturation"]=moisture.state()
 if reflection and reflection.active:reflection.sync()
 await super.capture(name)
 if name=="05-rain-outdoors" and rendered:
  var old_yaw:float=player.yaw;var old_pitch:float=player.pitch
  await aim(house.at(POOLS[0].x,POOLS[0].y,.012));apply_wet();reflection.sync();await super.capture("09-puddle-real-player");player.set_orientation(old_yaw,old_pitch)
 if name=="07-resumed-save" and qa:
  var disk:=read_save();assert(absf(float(disk.surface_moisture.saturation)-moisture.saturation)<.02,"wet state persisted across actual Continue")
  moisture_evidence["disk"]=disk.surface_moisture;moisture_evidence["after_restore"]=moisture.state();moisture_evidence["reflection_updates"]=reflection.updates if reflection else 0;moisture_evidence["physical_android"]=false;var f:=FileAccess.open(out.path_join("moisture-evidence.json"),FileAccess.WRITE);f.store_string(JSON.stringify(moisture_evidence,"\t"));f.close()
