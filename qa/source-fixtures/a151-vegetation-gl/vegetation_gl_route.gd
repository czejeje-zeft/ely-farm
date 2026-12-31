extends "res://a151_grass_r5_runtime_qa.gd"
# One real normal-New actual GL courtyard only. No Save/Menu, no rain replay.
const ADDON=preload("res://vegetation_light_qa.gd")
var vegetation_stages:Dictionary={}
var path_out:String
var original_world_protected:Dictionary={}
var fixed_collision:Dictionary={}
func sha(raw:PackedByteArray)->String:
 var h:=HashingContext.new();assert(h.start(HashingContext.HASH_SHA256)==OK and h.update(raw)==OK);return h.finish().hex_encode()
func collision_receipt(w:Node)->Dictionary:
 var owned:Array=[];var semantic:=PackedStringArray()
 for n in w.geometry.find_children("*","CollisionShape3D",true,false):
  var c:=n as CollisionShape3D;var p:=c.get_parent() as StaticBody3D
  if not p:continue
  assert(c.shape)
  var shape:Shape3D=c.shape;var data:Variant=null
  if shape is BoxShape3D:data=str(shape.size)
  elif shape is SphereShape3D:data=shape.radius
  elif shape is CapsuleShape3D or shape is CylinderShape3D:data=[shape.radius,shape.height]
  elif shape is ConcavePolygonShape3D:data=sha(var_to_bytes(shape.get_faces()))
  elif shape is ConvexPolygonShape3D:data=sha(var_to_bytes(shape.points))
  else:data=shape.get_class()
  var sem:Array=[str(c.global_transform),c.disabled,shape.get_class(),data,p.collision_layer,p.collision_mask]
  owned.append([str(c.get_path()),str(shape.get_instance_id()),sem])
  semantic.append(JSON.stringify(sem))
 assert(owned.size()==1003)
 semantic.sort()
 return {"count":owned.size(),"owner_sha256":JSON.stringify(owned).sha256_text(),"semantic_sha256":JSON.stringify(semantic).sha256_text()}
func canonical_protected(w:Node)->Dictionary:
 grass_gate(w,true)
 var facade:Dictionary=w.home.house.facade_a55_proof()
 assert(facade.all_wall_surfaces_exact_material and facade.solid_wall_meshes==108 and facade.white_gable_panels==4 and w.lights_a55.fixture_count==45 and w.lights_a55.entries.size()==75)
 var collision:=collision_receipt(w)
 assert(fixed_collision.is_empty() or fixed_collision==collision)
 var tile:MeshInstance3D=w.terrain_a151.tile
 assert(tile and not tile.is_visible_in_tree() and w.terrain_a151.native.active)
 var terrain:Dictionary=w.terrain_a151.geometry_receipt()
 var grass_full:Dictionary=w.grass_a150.fixed_receipt()
 var grass_static:Dictionary={}
 for key in ["sites_sha256","mask_sha256","height_grid_sha256"]:grass_static[key]=grass_full[key]
 return {"facade":facade,"fixtures":w.lights_a55.fixture_count,"source_light_count":w.lights_a55.entries.size(),"collision":collision,"source_terrain_geometry":terrain,"grass_source_static":grass_static,"source_tile_visible":tile.is_visible_in_tree(),"source_tile_shader":(tile.get_active_material(0) as ShaderMaterial).shader.code.sha256_text()}
func val(v:Variant)->Variant:
 if v is Resource:return {"id":str(v.get_instance_id()),"path":v.resource_path}
 if typeof(v) in [TYPE_BOOL,TYPE_INT,TYPE_FLOAT,TYPE_STRING,TYPE_NIL]:return v
 return str(v)
func mat_params(m:ShaderMaterial)->Dictionary:
 var d:Dictionary={"shader":m.shader.code.sha256_text(),"id":str(m.get_instance_id())}
 for u in m.shader.get_shader_uniform_list():d[u.name]=val(m.get_shader_parameter(u.name))
 return d
func physical(w:Node)->Dictionary:
 var camera:=get_viewport().get_camera_3d()
 var env:Environment=w.geometry.world_environment;var sun:DirectionalLight3D=w.geometry.sun
 var e:Dictionary={};var l:Dictionary={};var lights:Array=[]
 for k in ["ambient_light_source","ambient_light_energy","ambient_light_color","ambient_light_sky_contribution","reflected_light_source","tonemap_mode","tonemap_exposure","tonemap_white","fog_enabled","fog_density","fog_light_color","volumetric_fog_enabled","volumetric_fog_density","ssao_enabled","ssil_enabled","adjustment_enabled","adjustment_brightness","adjustment_contrast","adjustment_saturation"]: e[k]=val(env.get(k))
 for k in ["light_energy","light_color","light_specular","shadow_enabled","directional_shadow_max_distance","light_angular_distance","global_transform"]:l[k]=val(sun.get(k))
 for entry in w.lights_a55.entries:
  var li:Light3D=entry.light;lights.append([str(li.get_path()),li.light_energy,li.is_visible_in_tree(),li.shadow_enabled,li.light_cull_mask,str(li.global_transform)])
 var sky:Variant=w.climate_director.sky_shader
 var terrain:ShaderMaterial=w.terrain_a151.tile.get_active_material(0)
 var grass:Array=[]
 for row in w.grass_a150.rows:grass.append(mat_params(row.material))
 return {"camera_id":str(camera.get_instance_id()),"camera":str(camera.global_transform),"fov":camera.fov,"scale":get_viewport().scaling_3d_scale,"msaa":get_viewport().msaa_3d,"clock":w.simulation_climate.clock.state(),"sample":w.simulation_climate.sample(),"local_moisture":w.moisture.state(),"sun":l,"environment":e,"actual_lights":lights,"sky":mat_params(sky) if sky is ShaderMaterial else val(sky),"grass":grass,"source_tile_params":mat_params(terrain),"terrain_active":w.terrain_a151.native.active,"source_tile_visible":w.terrain_a151.tile.is_visible_in_tree(),"terrain_geometry":w.terrain_a151.geometry_receipt(),"fixture_count":w.lights_a55.fixture_count,"grass_fixed":w.grass_a150.fixed_receipt(),"save_absent":not FileAccess.file_exists(SAVE)}
func flush_report()->void:
 var f:=FileAccess.open(path_out.path_join("vegetation-gl-world.json"),FileAccess.WRITE);assert(f)
 f.store_string(JSON.stringify(report,"\t"));f.flush();f.close()
func capture(w:Node,out:String,tag:String)->Dictionary:
 var t0:=Time.get_ticks_usec()
 await super.render_shot(w,out,tag)
 var row:Dictionary=rows[-1].duplicate(true)
 var cam:=get_viewport().get_camera_3d()
 row["capture_wall_ms"]=float(Time.get_ticks_usec()-t0)/1000.
 row["png_sha256"]=FileAccess.get_sha256(out.path_join(tag+".png"))
 row["actual_fov"]=cam.fov;row["camera_id"]=str(cam.get_instance_id());row["actual_position"]=str(cam.global_position)
 row["position_residual_m"]=cam.global_position.distance_to(Vector3(-69.44052,1.616868,-77.75))
 row["basis_residual"]=maxf(cam.global_basis.x.distance_to(Vector3(0.,0.,-1.)),maxf(cam.global_basis.y.distance_to(Vector3(-.25,.968246,0.)),cam.global_basis.z.distance_to(Vector3(.968246,.25,0.))))
 row["physical"]=physical(w)
 report["capture_rows"]=rows.duplicate(true)
 report["last_actual_capture"]=row
 flush_report()
 assert(row.size==[1280,700] and is_equal_approx(float(row.scale),1.) and row.msaa==0)
 return row
func historical(w:Node,stamp:int,index:int,cloud:float)->void:
 var clock:Dictionary=w.simulation_climate.clock.state()
 clock.elapsed_game_ms=int((float(stamp)-float(clock.start_local_unix))*1000.);clock.fractional_game_ms=0.;clock.paused=true
 assert(w.simulation_climate.clock.restore(clock))
 w.simulation_climate._sync()
 var s:Dictionary=w.simulation_climate.sample()
 assert(int(s.seed)==149217 and int(s.source_index)==index and absf(float(s.cloud_cover_pct)-cloud)<.001 and int(s.nominal_local_unix)==stamp)
 w.climate_director.apply_sample();w.geometry.update_weather_appearance(s);w.apply_a55_sample(s)
 assert(w.lookdev_mode and not w.simulation_climate.running and not FileAccess.file_exists(SAVE))
func pose6(w:Node)->void:
 var camera:=get_viewport().get_camera_3d()
 var target:=Vector3(-75.25,.116868,-77.75)
 camera.global_position=target+Vector3(sqrt(36.-2.25),1.5,0.)
 camera.look_at(target,Vector3.UP)
 w.lawn_a54.refresh(true);w.stream_a54.refresh(true);w.micro60.refresh(true);w.gm66.refresh(true);w.gravel66.refresh(true);w.trees86.refresh(true)
 await get_tree().physics_frame
func baseline_gate(row:Dictionary)->void:
 # Always preserve the actual raw PNG and operands before this gate.
 assert(float(row.position_residual_m)<.0001 and absf(float(row.actual_fov)-72.)<.0001,"Native camera mismatch; raw saved before gate")
 assert(float(row.basis_residual)<.000002,"Actual camera basis differs from immutable GL rounded comparator")
func run()->void:
 assert(DisplayServer.get_name()!="headless" and RenderingServer.get_current_rendering_method()=="gl_compatibility")
 assert(ProjectSettings.get_setting("application/run/main_scene")==MENU and not FileAccess.file_exists(SAVE))
 path_out=OS.get_environment("ELY_A151_OUT");assert(not path_out.is_empty());DirAccess.make_dir_recursive_absolute(path_out)
 report["actual_backend"]="gl_compatibility";report["normal_new"]=false;report["save_continue_not_retested"]=true;report["no_rain_replay"]=true;report["visual_acceptance_not_claimed"]=true
 var menu:=await wait_scene(MENU);assert(menu and menu.continue_game.disabled)
 await click(menu.new_game);var w:=await wait_scene(WORLD);assert(w)
 await frames(4);grass_gate(w,true);report["new"]=w.grass_proof_a150;report["new_terrain"]=w.terrain_proof_a151
 var first:Dictionary=w.simulation_climate.clock.state();await frames(4)
 assert(w.simulation_climate.clock.state().elapsed_game_ms>first.elapsed_game_ms)
 original_world_protected=canonical_protected(w);fixed_collision=original_world_protected.collision
 report["normal_new"]=true;report["initial_protected"]=original_world_protected;flush_report()
 w.lookdev_mode=true;w.simulation_climate.running=false;w.set_process(false);w.set_physics_process(false)
 w.climate_director.process_mode=Node.PROCESS_MODE_DISABLED;w.lights_a55.process_mode=Node.PROCESS_MODE_DISABLED
 w.player.set_pov(false);w.player.set_control(false)
 get_window().mode=Window.MODE_WINDOWED;get_window().size=Vector2i(1280,700)
 get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_DISABLED
 historical(w,1811244600,29771,13.5);await pose6(w)
 report["clear_baseline"]=await capture(w,path_out,"baseline-clear6m");flush_report();baseline_gate(report.clear_baseline)
 historical(w,1809183600,29199,94.);await pose6(w)
 report["overcast_baseline"]=await capture(w,path_out,"baseline-overcast6m");flush_report();baseline_gate(report.overcast_baseline)
 # No duplicate world; A113 and exact near #6 actual owners, original-light
 # source inference then clear source F0/spec/backlight negative diagnostics.
 var addon:=ADDON.new();add_child(addon)
 var cap:=func(world:Node,out:String,tag:String)->Dictionary:return await capture(world,out,tag)
 var state:=func()->Dictionary:return physical(w)
 vegetation_stages["overcast"]=await addon.run_gl_focus(w,path_out,"overcast",cap,state)
 report["vegetation_stages"]=vegetation_stages;flush_report()
 historical(w,1811244600,29771,13.5);await pose6(w)
 vegetation_stages["clear"]=await addon.run_gl_focus(w,path_out,"clear",cap,state)
 report["vegetation_stages"]=vegetation_stages
 var final_protected:=canonical_protected(w)
 assert(final_protected==original_world_protected and not w.simulation_climate.running and not FileAccess.file_exists(SAVE))
 report["final_protected"]=final_protected;report["exact_protected_state_restored"]=true
 flush_report();addon.queue_free()
 print("A151_VEGETATION_GL_ACTUAL_DIAGNOSTIC_CAPTURED")
 get_tree().quit(0)
