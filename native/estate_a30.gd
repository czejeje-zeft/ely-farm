extends "res://estate.gd"
# The first actual playable full-map integration. Later farm systems and visual
# upgrades remain explicitly unqualified; canonical Rev07 layout is unchanged.
var home:EstateHomesteadA30
var moisture:=SurfaceMoistureA29.new()
var save_path:String
var loaded:Dictionary={}
var wet_tick:float=0.
var qa:bool=false
var resume_qa:bool=false
var route_a30:Array=[]
var evidence_a30:Array=[]
var out_a30:String
var travel_m:float=0.
func create_geometry()->EstateGeometry:
 return EstateGeometryA30.new()
func create_grass()->EstateGrass:
 return EstateGrassA30.new()
func create_climate_director()->ClimateDirector:
 var c:=ClimateDirectorA30.new();c.home=home;return c
func enable_candidate_climate(_args:PackedStringArray)->bool:
 return true
func configure_candidate_player()->void:
 home=(geometry as EstateGeometryA30).homestead;assert(home!=null)
 var meshes:=player.avatar.find_children("*","MeshInstance3D",false,false)
 player.setup_human_candidate(meshes[0],meshes[1],"res://assets/generated/human-a28/farmer-a28-"+("detail" if GameState.quality==2 else "eco")+".glb");assert(player.human_candidate)
 player.walk_motion_reference=.90;player.max_walk_animation_rate=1.72;player.human_animator.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
 if not player.sfx:player.sfx=EstateSFX.new();player.add_child(player.sfx)
 candidate_inventory=EstateInventory.new();home.setup_tools(candidate_inventory,self);candidate_tools={"watering-can":home.tool_can,"wooden-bucket":home.tool_bucket};player.configure_inventory(candidate_inventory);player.interaction_enabled=true
 player.position=home.to_global(home.house.at(3.35,18.2,.17));player.set_orientation(0.,-.06)
func candidate_inventory_for_base_restore(data:Dictionary)->Dictionary:return data
func candidate_saved_state()->Dictionary:
 if not GameState.resume_requested:return {}
 var d:=GameState.read_json(save_path)
 if d.get("version",0)!=2 or not d.get("position") is Array or d.position.size()!=3 or not d.get("doors") is Dictionary:return {}
 var inv:=EstateInventory.new();var clock:=WorldClimate.new();var wet:=SurfaceMoistureA29.new()
 for id in candidate_inventory.items:
  var item:Dictionary=candidate_inventory.items[id];inv.register_item(id,item.kind,candidate_inventory.world_position(id))
 if not inv.restore(candidate_inventory_for_base_restore(d.get("inventory",{}))) or not clock.restore(d.get("climate",{})) or not wet.restore(d.get("surface_moisture",{})):return {}
 if d.doors.size()!=home.house.doors.size():return {}
 for id in home.house.doors:
  if not d.doors.has(id) or d.doors[id].get("version",0)!=1:return {}
 var pos:=Vector3(float(d.position[0]),float(d.position[1]),float(d.position[2]));if not pos.is_finite():return {}
 loaded=d;return d
func _ready()->void:
 qa="--a30-qa" in OS.get_cmdline_user_args();resume_qa="--a30-resume-qa" in OS.get_cmdline_user_args();save_path="user://elyfarm-a30-qa-save.json" if qa or resume_qa else "user://elyfarm-a30-save.json"
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M2/estate-a30/"+("headless" if DisplayServer.get_name()=="headless" else "wide"));DirAccess.make_dir_recursive_absolute(out_a30)
 await super._ready()
 if loaded.is_empty():climate.absolute_minute=600.;climate_director.apply_sample()
 if not loaded.is_empty():
  assert(candidate_inventory.restore(candidate_inventory_for_base_restore(loaded.inventory)) and moisture.restore(loaded.surface_moisture))
  for id in home.house.doors:assert(home.house.doors[id].restore(loaded.doors[id]))
  player.set_pov(bool(loaded.third_person));player.velocity=Vector3.ZERO
 home.setup_reflection(get_viewport().get_camera_3d());home.apply_wet(moisture,get_viewport().get_camera_3d())
 for n in grass.find_children("*","MultiMeshInstance3D",true,false):n.layers=PlanarReflectionA29.GROUND_LAYER
 for l in overlay_root.find_children("*","Label",true,false):
  if l.text.begins_with("ELY FARM"):l.text="ELY FARM | ESTATE A30"
 if qa:call_deferred("actual_route")
 elif resume_qa:call_deferred("verify_resume")
func apply_quality()->void:
 super.apply_quality();if geometry.courtyard_relief:geometry.courtyard_relief.set_shader_parameter("relief_strength",0.)
 geometry.sun.shadow_enabled=true;geometry.sun.directional_shadow_max_distance=22. if GameState.quality==0 else 36.;geometry.sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS;get_viewport().scaling_3d_scale=.80 if GameState.quality==0 else (.90 if GameState.quality==1 else 1.0)
func make_pause()->void:
 pause_ui=Control.new();pause_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);overlay_root.add_child(pause_ui)
 var shade:=ColorRect.new();shade.color=Color(.04,.08,.06,.82);shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);pause_ui.add_child(shade)
 var center:=CenterContainer.new();center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);pause_ui.add_child(center);var panel:=PanelContainer.new();panel_style(panel);panel.custom_minimum_size=Vector2(380,0);center.add_child(panel);var box:=VBoxContainer.new();box.add_theme_constant_override("separation",9);panel.add_child(box)
 var title:=Label.new();title.text="PAUSED";title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;title.add_theme_font_size_override("font_size",29);box.add_child(title)
 ui_button(box,"Resume",toggle_pause);quality_button=ui_button(box,"Graphics: "+quality_name(),func():GameState.quality=(GameState.quality+1)%3;apply_quality();quality_button.text="Graphics: "+quality_name())
 ui_button(box,"Save estate",func():zone_label.text="Estate saved" if write_a30_save() else "Save failed");ui_button(box,"Save & Main Menu",save_and_menu);ui_button(box,"Save & Quit",save_and_quit);pause_ui.hide()
func save_and_menu()->void:
 if write_a30_save():
  Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_a30.tscn")
func save_and_quit()->void:
 if write_a30_save():get_tree().quit()
func state_a30()->Dictionary:
 var doors:Dictionary={};for id in home.house.doors:doors[id]=home.house.doors[id].state()
 return {"version":2,"position":[player.position.x,player.position.y,player.position.z],"yaw":player.yaw,"pitch":player.pitch,"third_person":player.third_person,"climate":climate.state(),"interactables":{"main_gate":geometry.main_gate.state()},"inventory":candidate_inventory.state(),"doors":doors,"surface_moisture":moisture.state()}
func write_a30_save()->bool:
 var temp:=save_path+".tmp";var f:=FileAccess.open(temp,FileAccess.WRITE);if f==null:return false
 f.store_string(JSON.stringify(state_a30(),"\t"));f.close();var src:=ProjectSettings.globalize_path(temp);var dest:=ProjectSettings.globalize_path(save_path);var bak:=dest+".bak"
 if FileAccess.file_exists(dest):
  if FileAccess.file_exists(bak):DirAccess.remove_absolute(bak)
  if DirAccess.rename_absolute(dest,bak)!=OK:return false
 if DirAccess.rename_absolute(src,dest)!=OK:
  if FileAccess.file_exists(bak):DirAccess.rename_absolute(bak,dest)
  return false
 return true
func save_player()->void:
 write_a30_save()
func ground_sound_surface(pos:Vector3)->String:
 if home:
  var local:=home.to_local(pos);var x:=local.x+7.5;var z:=local.z+9.
  if home.inside_at(pos) or (x>=0. and x<=7. and z>=9. and z<=11.4):return "wood"
  if z>=11.7 and z<=25.5 and absf(x-home.path_x(z))<.70:return "gravel"
 return super.ground_sound_surface(pos)
func _process(dt:float)->void:
 super._process(dt)
 if not is_instance_valid(climate) or not is_instance_valid(home):return
 if climate.running:moisture.advance(minf(dt,1.)*WorldClimate.GAME_MINUTES_PER_SECOND,float(climate.sample().rain))
 wet_tick+=dt
 if wet_tick>.22:
  wet_tick=0.;var cam:=get_viewport().get_camera_3d();if cam:home.apply_wet(moisture,cam)
  if is_instance_valid(zone_label):
   var x:float=player.position.x+200.;var z:float=player.position.z+125.;var zone:String="Private residence" if Rect2(112,18,31,50).has_point(Vector2(x,z)) else "Estate"
   for key in geometry.plan.zones:
    var r:Array=geometry.plan.zones[key];if Rect2(r[0],r[1],r[2],r[3]).has_point(Vector2(x,z)):zone=str(key).capitalize()
   zone_label.text="%s | %.0f, %.0f m | Day %d %s"%[zone,x,z,climate.sample().day,climate.time_label()]
func aim_a30(world:Vector3)->void:
 var d:=world-player.head.global_position;player.set_orientation(atan2(-d.x,-d.z),atan2(d.y,Vector2(d.x,d.z).length()));for i in range(8):await get_tree().physics_frame
func tap_a30(action:String)->void:
 Input.action_press(action);for i in range(3):await get_tree().physics_frame
 Input.action_release(action);for i in range(4):await get_tree().physics_frame
func walk_a30(target:Vector3,label:String,run:bool=false)->void:
 var initial:=player.global_position;var distance:float=Vector2(target.x-initial.x,target.z-initial.z).length();var max_frames:int=ceili(distance/(3.4 if run else 1.45)*60.*1.8)+120;var frames:int=0;var prev:=initial;var travelled:float=0.
 if run:Input.action_press("run")
 Input.action_press("forward")
 for i in range(max_frames):
  var d:=target-player.global_position;d.y=0.;if d.length()<(.28 if run else .115):break
  player.set_orientation(atan2(-d.x,-d.z),-.055);await get_tree().physics_frame;travelled+=prev.distance_to(player.global_position);prev=player.global_position;frames+=1
 Input.action_release("forward");if run:Input.action_release("run")
 for i in range(6):await get_tree().physics_frame
 var error:=Vector2(target.x-player.position.x,target.z-player.position.z).length();route_a30.append({"label":label,"target_plan":[target.x+200.,target.z+125.],"actual_plan":[player.position.x+200.,player.position.z+125.],"actual_input_frames":frames,"actual_travel_m":travelled,"error_m":error});travel_m+=travelled;var cp:=FileAccess.open(out_a30.path_join("route-checkpoints.json"),FileAccess.WRITE);cp.store_string(JSON.stringify({"actual_travel_m":travel_m,"route":route_a30},"\t"));cp.close();print("A30_ROUTE ",route_a30[-1]);assert(error<.48,"failed actual route "+label+" error "+str(error))
func home_target(x:float,z:float)->Vector3:
 return home.to_global(home.house.at(x,z,.12))
func shot_a30(name:String)->void:
 if DisplayServer.get_name()=="headless":return
 for i in range(8):await RenderingServer.frame_post_draw
 var intervals:Array[float]=[];var last:int=Time.get_ticks_usec();for i in range(45):
  await RenderingServer.frame_post_draw;var now:int=Time.get_ticks_usec();intervals.append(float(now-last)/1000.);last=now
 intervals.sort();var im:=get_viewport().get_texture().get_image();assert(im.save_png(out_a30.path_join(name+".png"))==OK);evidence_a30.append({"file":name+".png","position_plan":[player.position.x+200.,player.position.z+125.],"median_fps":1000./intervals[intervals.size()/2],"p95_frame_ms":intervals[int(intervals.size()*.95)],"native_primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)})
func actual_route()->void:
 assert(geometry.roots.size()==3 and geometry.plan.points.size()==171 and geometry.animal_sites.size()==206 and geometry.crop_sites.size()==14805)
 var corner:=home.to_global(home.house.at(0.,0.,0.));assert(absf(corner.x+200.-122.)<.001 and absf(corner.z+125.-26.)<.001,"canonical physical L-house corner")
 assert(home.house.doors.size()==15 and home.house.window_count==16 and home.house.furniture_count==44 and geometry.hydrography!=null and geometry.main_gate!=null)
 player.set_pov(false);await shot_a30("01-native-estate-spawn");await walk_a30(home_target(3.9,15.),"source lawn");await walk_a30(home_target(3.35,11.7),"source ramp");await walk_a30(home_target(3.35,10.14),"deck");await walk_a30(home_target(1.05,11.05),"bench");await aim_a30(home.tool_can.global_position+Vector3.UP*home.tool_can.bounds.size.y*.53);assert(player.focused_interactable==home.tool_can);await tap_a30("interact");await tap_a30("equip_toggle");assert(candidate_inventory.equipped=="watering-can");await walk_a30(home_target(3.35,10.14),"entry approach");var door:EstateDoor=home.house.doors["front-entry"];await aim_a30(door.panel.to_global(Vector3(EstateDoor.WIDTH*.5,1.2,0)));assert(player.focused_interactable==door);await tap_a30("interact");for i in range(70):await get_tree().physics_frame
 assert(door.opened and not door.moving);await aim_a30(door.panel.to_global(Vector3(EstateDoor.WIDTH*.5,1.2,0)));assert(player.focused_interactable==door,"actual open panel focus");await tap_a30("interact");for i in range(70):await get_tree().physics_frame
 assert(not door.opened and not door.moving);player.set_orientation(0.,-.08);for i in range(8):await get_tree().physics_frame
 assert(player.focused_interactable==door);await tap_a30("interact");for i in range(70):await get_tree().physics_frame
 assert(door.opened and not door.moving);await walk_a30(home_target(3.35,8.1),"actual furnished interior");await shot_a30("02-actual-furnished-interior");await walk_a30(home_target(3.35,10.14),"exit");await walk_a30(home_target(3.35,11.7),"ramp down");await walk_a30(home_target(3.9,15.),"garden");await walk_a30(home_target(3.35,24.),"full courtyard path");player.set_pov(true);player.set_orientation(0.,-.12);await shot_a30("03-courtyard-to-estate");player.set_pov(false);toggle_map();assert(map_ui.visible and not player.control_enabled);toggle_map();assert(player.control_enabled)
 for row in [[125.0,52.5,"private yard exit"],[125.0,61.,"garage west clearance"],[125.,68.8,"orchard edge"],[125.,102.8,"east of greenhouse rows"],[75.,102.8,"canonical greenhouse first bay south apron"]]:await walk_a30(geometry.v(row[0],row[1]),row[2],true)
 await aim_a30(geometry.v(75.,87.5,1.5));await shot_a30("04-canonical-greenhouse-exterior")
 for row in [[125.,104.,"return from greenhouse apron"],[145.5,105.,"farm service path"],[170.,120.,"feedbank road"],[172.,131.,"feedbank exterior"]]:await walk_a30(geometry.v(row[0],row[1]),row[2],true)
 await shot_a30("05-feedbank-exterior");await walk_a30(geometry.v(172.,123.),"main road south",true)
 for row in [[250.,123.,"main farm road 250m"],[330.,123.,"main farm road 330m"],[396.5,122.,"entry gate approach"]]:await walk_a30(geometry.v(row[0],row[1]),row[2],true)
 await walk_a30(geometry.v(397.25,122.),"gate interaction distance");player.set_orientation(-PI*.5,-.16);for i in range(8):await get_tree().physics_frame
 assert(player.focused_interactable==geometry.main_gate,"actual canonical gate raycast");await tap_a30("interact");for i in range(90):await get_tree().physics_frame
 assert(geometry.main_gate.target_open and not geometry.main_gate.moving);await walk_a30(geometry.v(403.,122.),"actual open gate crossing");await shot_a30("06-actual-main-gate-open");await walk_a30(geometry.v(418.,122.),"external access road",true);await aim_a30(geometry.v(437.,122.,.4));await shot_a30("07-road-and-river");assert(write_a30_save());var d:=GameState.read_json(save_path);assert(d.interactables.main_gate.open and d.doors["front-entry"].open and d.inventory.equipped=="watering-can")
 var r:={"rendered":DisplayServer.get_name()!="headless","world_ha":10,"canonical_bounds_m":[400,250],"actual_travel_m":travel_m,"route":route_a30,"renders":evidence_a30,"source_human":player.human_source_path,"door_count":home.house.doors.size(),"windows":home.house.window_count,"furniture":home.house.furniture_count,"canonical_original_plants":geometry.plan.points.size(),"canonical_livestock_sites":geometry.animal_sites.size(),"canonical_crop_sites":geometry.crop_sites.size(),"physical_gate_crossing":true,"save_version":d.version,"home_tree_reposition":home.placement_changes,"physical_android":false,"note":"A30 full-map traversal and furnished homestead candidate; old farm proxies are not accepted finished assets."}
 var f:=FileAccess.open(out_a30.path_join("route.json"),FileAccess.WRITE);f.store_string(JSON.stringify(r,"\t"));f.close();print("ESTATE_A30_ROUTE_OK ",r);get_tree().quit()
func verify_resume()->void:
 assert(loaded.get("version",0)==2 and home.house.doors["front-entry"].opened and geometry.main_gate.target_open and candidate_inventory.equipped=="watering-can")
 var expected:=Vector3(loaded.position[0],loaded.position[1],loaded.position[2]);assert(player.position.distance_to(expected)<.3);await shot_a30("08-actual-resume");print("ESTATE_A30_RESUME_OK position=",player.position," equipped=",candidate_inventory.equipped);get_tree().quit()
