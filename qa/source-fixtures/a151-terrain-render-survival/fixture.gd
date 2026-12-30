extends Node3D
## Ordinary native Terrain3D draw-survival only. No GPU readback, no A151 source bank.
var out:String
var steps:Array=[]
var started:int
var cam:Camera3D
var terrain:Variant
var ordinary:MeshInstance3D
var last_counts:Dictionary={}
var region_receipt:Dictionary={}
var material_receipt:Dictionary={}
func mark(phase:String,state:String,extra:Dictionary={}) -> void:
 var row:Dictionary={"phase":phase,"state":state,"elapsed_ms":Time.get_ticks_msec()-started,"process_frame":Engine.get_process_frames(),"physics_frame":Engine.get_physics_frames(),"extra":extra}
 steps.append(row)
 print("T3D_MOBILE_SURVIVAL ",phase," ",state," ",JSON.stringify(row))
 var f:=FileAccess.open(out.path_join("milestones.jsonl"),FileAccess.READ_WRITE if FileAccess.file_exists(out.path_join("milestones.jsonl")) else FileAccess.WRITE)
 if f:
  f.seek_end();f.store_line(JSON.stringify(row));f.flush();f.close()
func reject(phase:String,why:String)->bool:
 mark(phase,"REJECTED",{"reason":why})
 get_tree().quit(1);return false
func counters()->Dictionary:
 return {"draws":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),"objects":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)}
func collision_receipt()->Dictionary:
 if not is_instance_valid(terrain) or not terrain.is_inside_tree():return {"ok":false,"reason":"terrain node not initialized"}
 var manager:Variant=terrain.get_collision()
 if not is_instance_valid(manager):return {"ok":false,"reason":"collision manager not initialized"}
 var rid:RID=manager.get_rid()
 var shapes:int=terrain.find_children("*","CollisionShape3D",true,false).size()
 var bodies:int=terrain.find_children("*","StaticBody3D",true,false).size()
 var mode:int=terrain.collision_mode
 return {"ok":mode==0 and not rid.is_valid() and shapes==0 and bodies==0,"mode":mode,"manager_exists":true,"body_rid_valid":rid.is_valid(),"descendant_shapes":shapes,"descendant_bodies":bodies}
func settle(phase:String)->bool:
 var count:Array[int]=[0]
 var callback:=func():count[0]+=1
 RenderingServer.frame_post_draw.connect(callback)
 var deadline:=Time.get_ticks_msec()+12000
 while count[0]<3:
  await get_tree().process_frame
  if Time.get_ticks_msec()>deadline:
   RenderingServer.frame_post_draw.disconnect(callback)
   return reject(phase,"three actual frame_post_draw events unavailable")
 RenderingServer.frame_post_draw.disconnect(callback)
 last_counts=counters()
 var extra:Dictionary={"post_draw_events":count[0],"actual_render_info":last_counts}
 if phase in ["add-hidden-node","material-config","one-small-texture-bank","one-small-region","visible-terrain-draw","hide-terrain-restore"]:
  var collision:=collision_receipt()
  if not collision.ok:return reject(phase,"disabled collision RID/descendants changed after actual frames")
  extra["collision"]=collision
 mark(phase,"END",extra)
 return true
func hash_bytes(bytes:PackedByteArray)->String:
 var c:=HashingContext.new();c.start(HashingContext.HASH_SHA256);c.update(bytes);return c.finish().hex_encode()
func _ready()->void:
 started=Time.get_ticks_msec();out=OS.get_environment("ELY_T3D_MOBILE_SURVIVAL_OUT")
 if out.is_empty() or "--terrain3d-mobile-draw-survival" not in OS.get_cmdline_user_args() or DisplayServer.get_name()=="headless" or RenderingServer.get_current_rendering_method()!="mobile" or RenderingServer.get_current_rendering_driver_name()!="vulkan" or RenderingServer.get_rendering_device()==null:
  print("T3D_MOBILE_SURVIVAL explicit actual Mobile Vulkan required");get_tree().quit(1);return
 if Engine.get_version_info().get("hash","")!="6b1d9928daae3867beddb1110a99468b4b09cf34" or not ClassDB.class_exists("Terrain3D") or not ClassDB.class_exists("Terrain3DTextureAsset"):
  print("T3D_MOBILE_SURVIVAL pinned engine/extension unavailable");get_tree().quit(1);return
 if DirAccess.make_dir_recursive_absolute(out)!=OK or FileAccess.file_exists(out.path_join("milestones.jsonl")):
  get_tree().quit(1);return
 mark("ordinary-scene","BEGIN")
 var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color(.18,.25,.36);env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_energy=.35;add_child(env)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-55.,-30.,0.);sun.light_energy=1.;sun.shadow_enabled=false;add_child(sun)
 cam=Camera3D.new();cam.cull_mask=1;cam.far=90.;add_child(cam);cam.position=Vector3(25.,9.,40.);cam.look_at(Vector3(32.,3.,32.));cam.current=true
 ordinary=MeshInstance3D.new();ordinary.mesh=BoxMesh.new();ordinary.position=Vector3(32.,4.,32.);ordinary.layers=1;ordinary.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(ordinary)
 mark("ordinary-scene","RETURN",{"renderer":RenderingServer.get_current_rendering_method(),"driver":RenderingServer.get_current_rendering_driver_name(),"adapter":RenderingServer.get_video_adapter_name()})
 if not await settle("ordinary-scene"):return
 var base:=last_counts.duplicate()
 if int(base.draws)<1 or int(base.primitives)<1:reject("ordinary-scene","ordinary visible draw unavailable");return
 mark("instantiate-only","BEGIN")
 terrain=ClassDB.instantiate("Terrain3D")
 if not is_instance_valid(terrain) or terrain.is_inside_tree():reject("instantiate-only","standalone class unavailable");return
 mark("instantiate-only","RETURN")
 if not await settle("instantiate-only"):return
 mark("add-hidden-node","BEGIN")
 terrain.name="SyntheticTerrainOneRegion"
 terrain.free_editor_textures=false
 terrain.render_layers=1<<31;terrain.ocean_enabled=false
 terrain.mesh_lods=3;terrain.mesh_size=16;terrain.tessellation_level=0;terrain.vertex_spacing=.5
 terrain.set("cast_shadows",0)
 add_child(terrain);terrain.set_camera(cam)
 # Official Terrain3D v1.1 creates its collision manager in ENTER_TREE; the
 # pre-tree setter is a no-op. Disable immediately in the same synchronous tick.
 var prior_collision:=collision_receipt()
 if not prior_collision.get("manager_exists",false):reject("add-hidden-node","post-ENTER_TREE collision manager unavailable");return
 terrain.set_collision_mode(0)
 var disabled_collision:=collision_receipt()
 mark("add-hidden-node","RETURN",{"camera_is_bound":terrain.get_camera()==cam,"layers":terrain.render_layers,"collision_mode":terrain.collision_mode,"before_disable":prior_collision,"after_disable":disabled_collision,"disabled_before_first_await":true})
 if terrain.get_camera()!=cam or (int(terrain.render_layers)&int(cam.cull_mask))!=0 or not disabled_collision.ok:reject("add-hidden-node","hidden/camera/collision zero-RID gate");return
 if not await settle("add-hidden-node"):return
 mark("material-config","BEGIN")
 terrain.region_size=128
 terrain.material.world_background=0
 terrain.material.auto_shader_enabled=false
 terrain.material.show_checkered=false
 # The official v1.1 default generated shader, not a custom shader or A151. Keep
 # feature set small without touching the original Compatibility-only project.
 terrain.material.max_regions=128
 mark("material-config","RETURN",{"region_size":terrain.region_size,"spacing":terrain.vertex_spacing,"mesh_size":terrain.mesh_size,"mesh_lods":terrain.mesh_lods,"max_regions":terrain.material.max_regions,"override_enabled":terrain.material.is_shader_override_enabled()})
 if terrain.region_size!=128 or terrain.vertex_spacing!=.5 or terrain.mesh_size!=16 or terrain.mesh_lods!=3 or terrain.material.max_regions!=128 or terrain.material.is_shader_override_enabled():reject("material-config","official native material config differs");return
 if not await settle("material-config"):return
 mark("one-small-texture-bank","BEGIN")
 var al:=Image.create_empty(16,16,false,Image.FORMAT_RGBA8)
 var nr:=Image.create_empty(16,16,false,Image.FORMAT_RGBA8)
 for y in range(16):
  for x in range(16):
   al.set_pixel(x,y,Color8(110+8*(x%2),95+8*(y%2),73,128))
   nr.set_pixel(x,y,Color8(128,128,255,180))
 if al.generate_mipmaps()!=OK or nr.generate_mipmaps()!=OK:reject("one-small-texture-bank","synthetic input mip allocation");return
 var asset:Variant=ClassDB.instantiate("Terrain3DTextureAsset")
 asset.id=0;asset.name="SyntheticOnly";asset.uv_scale=1.;asset.detiling_rotation=0.;asset.detiling_shift=0.;asset.normal_depth=.9
 asset.albedo_texture=ImageTexture.create_from_image(al);asset.normal_texture=ImageTexture.create_from_image(nr)
 var list:Array=Array([],TYPE_OBJECT,&"Terrain3DTextureAsset",null);list.append(asset)
 terrain.assets.set_texture_list(list)
 material_receipt={"synthetic_only":true,"input_calculated_before_upload":true,"maps":2,"size":[16,16],"mips":al.get_mipmap_count(),"albedo_input_sha":hash_bytes(al.get_data()),"normal_input_sha":hash_bytes(nr.get_data()),"texture_count":terrain.assets.get_texture_count(),"asset_array_rids_valid":terrain.assets.get_albedo_array_rid().is_valid() and terrain.assets.get_normal_array_rid().is_valid()}
 mark("one-small-texture-bank","RETURN",material_receipt)
 if material_receipt.texture_count!=1 or material_receipt.mips!=4 or not material_receipt.asset_array_rids_valid:reject("one-small-texture-bank","texture bank metadata mismatch");return
 if not await settle("one-small-texture-bank"):return
 mark("one-small-region","BEGIN")
 var hb:=PackedByteArray();hb.resize(128*128*4)
 var cb:=PackedByteArray();cb.resize(128*128*4);cb.fill(0)
 for z in range(128):
  for x in range(128):
   hb.encode_float((z*128+x)*4,3.+float(x%8)*.01)
 var hi:=Image.create_from_data(128,128,false,Image.FORMAT_RF,hb)
 var ci:=Image.create_from_data(128,128,false,Image.FORMAT_RF,cb)
 var co:=Image.create_empty(128,128,false,Image.FORMAT_RGBA8);co.fill(Color8(255,255,255,128))
 var maps:Array[Image]=[hi,ci,co]
 terrain.data.import_images(maps,Vector3.ZERO)
 region_receipt={"synthetic_only":true,"region_size":128,"regions":terrain.data.get_regions_active().size(),"height_input_sha":hash_bytes(hb),"control_input_sha":hash_bytes(cb),"color_input_sha":hash_bytes(co.get_data()),"location":str(terrain.data.get_region_locations()),"native_cpu_height":terrain.data.get_height(Vector3(20.,0.,20.)),"native_cpu_control_base":terrain.data.get_control_base_id(Vector3(20.,0.,20.)),"native_cpu_control_hole":terrain.data.get_control_hole(Vector3(20.,0.,20.)),"collision_mode":terrain.collision_mode,"hidden":(int(terrain.render_layers)&int(cam.cull_mask))==0}
 mark("one-small-region","RETURN",region_receipt)
 if region_receipt.regions!=1 or not is_finite(float(region_receipt.native_cpu_height)) or absf(float(region_receipt.native_cpu_height)-3.)>.00001 or region_receipt.native_cpu_control_base!=0 or region_receipt.native_cpu_control_hole or not region_receipt.hidden:reject("one-small-region","CPU region contract differs");return
 if not await settle("one-small-region"):return
 var hidden:=last_counts.duplicate()
 mark("visible-terrain-draw","BEGIN")
 terrain.render_layers=(1<<31)|1
 mark("visible-terrain-draw","RETURN",{"render_layers":terrain.render_layers,"camera_layers":cam.cull_mask,"native_region_count":terrain.data.get_regions_active().size()})
 if not await settle("visible-terrain-draw"):return
 var visible:=last_counts.duplicate()
 if int(visible.draws)<=int(hidden.draws) or int(visible.primitives)<=int(hidden.primitives):reject("visible-terrain-draw","no actual terrain render submission delta");return
 mark("hide-terrain-restore","BEGIN")
 terrain.render_layers=1<<31
 mark("hide-terrain-restore","RETURN")
 if not await settle("hide-terrain-restore"):return
 var restored:=last_counts.duplicate()
 if restored.draws!=hidden.draws or restored.primitives!=hidden.primitives:reject("hide-terrain-restore","actual render counters did not restore");return
 mark("teardown","BEGIN")
 terrain.queue_free()
 mark("teardown","RETURN")
 if not await settle("teardown"):return
 var f:=FileAccess.open(out.path_join("proof.json"),FileAccess.WRITE)
 if not f:reject("teardown","proof output failed");return
 f.store_string(JSON.stringify({"actual_native_draw_survival":true,"renderer":RenderingServer.get_current_rendering_method(),"driver":RenderingServer.get_current_rendering_driver_name(),"adapter":RenderingServer.get_video_adapter_name(),"fixture_not_world":true,"synthetic_only":true,"no_a151_bank":true,"no_gpu_readback":true,"no_screenshot":true,"no_physical_android_claim":true,"no_production_claim":true,"material":material_receipt,"region":region_receipt,"ordinary":base,"hidden":hidden,"visible":visible,"restored":restored,"milestones":steps},"  "));f.flush();f.close()
 print("T3D_MOBILE_SYNTHETIC_DRAW_SURVIVAL_PASS");get_tree().quit(0)

