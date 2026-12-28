extends "res://estate_a66.gd"
var a67_rows:Array=[]
var candidate_light:bool=false
var applied_materials:int=0
var exact_reentry:Dictionary={}
func a33_path()->String:return "user://elyfarm-a67-visual-profile.json"
func _ready()->void:
 await super._ready()
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/foliage-a67/compatibility");DirAccess.make_dir_recursive_absolute(out_a30)
 climate.running=false;climate_director.process_mode=Node.PROCESS_MODE_DISABLED;player.set_pov(false);call_deferred("run_a67")
func apply_a55_sample(s:Dictionary)->void:
 super.apply_a55_sample(s)
 if candidate_light:
  # Preserve A55 night and dusk; daylight physically stronger and less flat.
  var w:float=smoothstep(.25,.85,s.daylight);var cloud:float=s.cloud;var day:float=s.daylight
  geometry.sun.light_energy=lerpf(geometry.sun.light_energy,day*lerpf(1.06,.37,cloud),w)
  geometry.world_environment.ambient_light_energy=lerpf(geometry.world_environment.ambient_light_energy,lerpf(.105,.30,day)*lerpf(1.,.90,s.rain),w)
func swap_foliage()->void:
 var seen:Dictionary={}
 for root_node in [geometry,lawn_a54,stream_a54]:
  for n in root_node.find_children("*","MeshInstance3D",true,false):
   if not n.mesh:continue
   for i in range(n.mesh.get_surface_count()):
    var m:Material=n.get_active_material(i)
    if m is ShaderMaterial:swap_once(m,seen)
  for n in root_node.find_children("*","MultiMeshInstance3D",true,false):
   if not n.multimesh or not n.multimesh.mesh:continue
   for i in range(n.multimesh.mesh.get_surface_count()):
    var m:Material=n.multimesh.mesh.surface_get_material(i)
    if m is ShaderMaterial:swap_once(m,seen)
 assert(applied_materials>12)
func swap_once(m:ShaderMaterial,seen:Dictionary)->void:
 if seen.has(m.get_instance_id()):return
 seen[m.get_instance_id()]=true
 var path:=m.shader.resource_path
 if path.ends_with("grass_a54_leaf.gdshader"):swap_shader_a54(m,"res://grass_a67_leaf.gdshader");applied_materials+=1
 elif path.ends_with("grass_a57_leaf.gdshader"):swap_shader_a54(m,"res://grass_lawn_a67_leaf.gdshader");applied_materials+=1
 elif path.ends_with("crop_a54_leaf.gdshader"):swap_shader_a54(m,"res://crop_a67_leaf.gdshader");applied_materials+=1
func capture_a67(s:Dictionary,minute:float,tag:String)->void:
 set_time_a55(minute);await staged_view(s.at,s.target);lawn_a54.refresh(true);stream_a54.refresh(true);gm66.refresh(true);gravel66.refresh(true)
 var row:=await measure(s.id,tag);row["climate"]=climate.sample();row["direct_light"]=geometry.sun.light_energy;row["ambient_light"]=geometry.world_environment.ambient_light_energy;a67_rows.append(row)
func run_a67()->void:
 # Actual fish cell nearest current agent, not a guessed point on the ditch.
 var fish0:Dictionary=fish_school.fish[0];var fp:Vector2=fish0.position;var cell:Dictionary=fish_school.cells[fish0.species];var eye:=fp+(Vector2(1.7,0.) if cell.edge=="west" else Vector2(0.,1.7))
 await staged_view(eye,geometry.v(fp.x,fp.y,-.45))
 fish_school.optimized_visuals=false;fish_school.update_visuals();var before:int=fish_school.visible_count
 fish_school.optimized_visuals=true;fish_school.update_visuals();var after:int=fish_school.visible_count
 assert(before>0 and before==after,"same actual fish re-entry visibility with exact fast culling");exact_reentry={"species":fish0.species,"baseline_visible":before,"optimized_visible":after};print("A67_FISH_REENTRY_EXACT ",exact_reentry)
 var clear:=0.;var cloudy:=0.
 for i in range(390,1440*5,15):
  climate.absolute_minute=float(i);var s:=climate.sample()
  if clear==0. and s.daylight>.95 and s.cloud<.2:clear=float(i)
  if cloudy==0. and s.daylight>.95 and s.cloud>.55 and s.cloud<.8:cloudy=float(i)
  if clear>0. and cloudy>0.:break
 assert(clear>0. and cloudy>0.)
 var sites=[{"id":"courtyard","at":Vector2(124.,44.),"target":geometry.v(130.,29.,1.3)},{"id":"road-crops","at":Vector2(120.,123.),"target":geometry.v(150.,123.,1.)},{"id":"forage-edge","at":Vector2(123.,127.),"target":geometry.v(125.,130.,.25)},{"id":"corn-close","at":Vector2(120.,120.),"target":geometry.v(120.6,116.5,.9)}]
 for s in sites:await capture_a67(s,clear,"old-clear")
 await capture_a67(sites[1],cloudy,"old-cloudy")
 swap_foliage()
 for s in sites:await capture_a67(s,clear,"leaf-clear")
 candidate_light=true
 for s in sites:await capture_a67(s,clear,"leaf-light-clear")
 await capture_a67(sites[1],cloudy,"leaf-light-cloudy")
 assert(lights_a55.fixture_count==45 and not use_a56_facade());var f:=FileAccess.open(out_a30.path_join("visual.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native":true,"samples":a67_rows,"changed_leaf_materials":applied_materials,"facade":"A55 original unchanged","physical_android":false,"fish_reentry":exact_reentry},"\t"));f.close();print("A67_FOLIAGE_NATIVE_PASS ",applied_materials," ",a67_rows.size());get_tree().quit()
