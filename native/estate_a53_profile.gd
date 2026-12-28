extends "res://estate_a52.gd"
# Matched actual 45-frame GPU/CPU probes; diagnostic-only hidden layers never
# enter a player save or release build.
var profile:Array=[]
var terrain_nodes:Array[MeshInstance3D]=[]
var terrain_original:Array[Material]=[]
var flat:StandardMaterial3D
var base_scale:float
var base_msaa:int
func a33_path()->String:return "user://elyfarm-a53-profile-save.json"
func profile_enabled()->bool:return true
func _ready()->void:
 await super._ready()
 if not profile_enabled():return
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/profile-a53/wide");DirAccess.make_dir_recursive_absolute(out_a30)
 for n in geometry.find_children("*","MeshInstance3D",true,false):
  if n.material_override is ShaderMaterial and n.material_override in geometry.terrain_materials:terrain_nodes.append(n);terrain_original.append(n.material_override)
 assert(terrain_nodes.size()>=5)
 flat=StandardMaterial3D.new();flat.albedo_color=Color("#64754b");flat.roughness=.9
 lookdev_mode=true;climate.running=false;climate.absolute_minute=602.;climate_director.apply_sample();player.set_pov(false);living.process_mode=Node.PROCESS_MODE_DISABLED;fish_school.process_mode=Node.PROCESS_MODE_DISABLED
 base_scale=get_viewport().scaling_3d_scale;base_msaa=get_viewport().msaa_3d;call_deferred("run_profile")
func staged_view(at:Vector2,target:Vector3)->void:
 player.position=geometry.v(at.x,at.y,.08);player.velocity=Vector3.ZERO;await aim_a30(target);geometry.foliage.update_near(true);grass.rebuild();await wait_ticks(15)
func layer_set(which:String,enabled:bool)->void:
 match which:
  "grass":grass.visible=enabled
  "trees":geometry.foliage.visible=enabled
  "source_crops":(geometry as EstateGeometryA47).source_crops.visible=enabled
  "legacy_crops":
   for node in geometry.crop_batches:node.visible=enabled
  "animals":living.visible=enabled
  "vehicle":(geometry as EstateGeometryA49).garage.visible=enabled
  "legacy_farm":geometry.roots["farm"].visible=enabled
  "legacy_home":geometry.roots["home"].visible=enabled
  "legacy_greenhouse":geometry.roots["greenhouse"].visible=enabled
  "shadows":geometry.sun.shadow_enabled=enabled
  "terrain_shader":
   for i in range(terrain_nodes.size()):terrain_nodes[i].material_override=terrain_original[i] if enabled else flat
func measure(site:String,variant:String)->Dictionary:
 var n:=45;for i in range(8):await RenderingServer.frame_post_draw
 var intervals:Array[float]=[];var last:=Time.get_ticks_usec();var cpu:Array[float]=[];var draws:Array[int]=[];var tris:Array[int]=[]
 for i in range(n):
  await RenderingServer.frame_post_draw;var now:=Time.get_ticks_usec();intervals.append(float(now-last)/1000.);last=now;cpu.append(Performance.get_monitor(Performance.TIME_PROCESS)*1000.);draws.append(int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)));tris.append(int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)))
 intervals.sort();cpu.sort();draws.sort();tris.sort();var file:=site+"-"+variant+".png";assert(get_viewport().get_texture().get_image().save_png(out_a30.path_join(file))==OK)
 var record:Dictionary={"site":site,"variant":variant,"file":file,"median_fps":1000./intervals[n/2],"p95_frame_ms":intervals[int(n*.95)],"median_process_ms":cpu[n/2],"median_draw_calls":draws[n/2],"median_primitives":tris[n/2],"camera_position":str(get_viewport().get_camera_3d().global_position),"orientation":str(get_viewport().get_camera_3d().global_basis)}
 print("A53_REAL_PROFILE ",record);return record
func run_profile()->void:
 assert(DisplayServer.get_name()!="headless")
 var sites=[{"id":"courtyard","at":Vector2(124.,44.),"target":geometry.v(130.,29.,1.3),"layers":["grass","trees","terrain_shader","legacy_home","shadows"]},{"id":"crop-lane","at":Vector2(120.,123.),"target":geometry.v(170.,123.,1.0),"layers":["grass","source_crops","legacy_crops","terrain_shader","legacy_farm","shadows"]},{"id":"animal-pond","at":Vector2(296.,213.6),"target":geometry.v(296.,205.,.05),"layers":["animals","grass","trees","terrain_shader","legacy_farm","shadows"]},{"id":"garage","at":Vector2(136.,61.),"target":geometry.v(136.,54.,1.2),"layers":["vehicle","grass","trees","terrain_shader","legacy_home","shadows"]}]
 for s in sites:
  await staged_view(s.at,s.target);profile.append(await measure(s.id,"baseline"))
  for l in s.layers:
   layer_set(l,false);profile.append(await measure(s.id,"without-"+l));layer_set(l,true)
  profile.append(await measure(s.id,"baseline-repeat"))
  get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_2X;profile.append(await measure(s.id,"full-resolution-msaa2"));get_viewport().scaling_3d_scale=base_scale;get_viewport().msaa_3d=base_msaa
 var f:=FileAccess.open(out_a30.path_join("profile.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"rendered":true,"native_resolution":[get_viewport().size.x,get_viewport().size.y],"samples":profile,"note":"Diagnostic visibility changes only; sequential matched camera/time, simulation actors frozen for isolation and baseline repeat; no disabled-layer result accepted as a playable optimization."},"\t"));f.close();print("A53_NATIVE_PROFILE_OK ",profile.size());get_tree().quit()
