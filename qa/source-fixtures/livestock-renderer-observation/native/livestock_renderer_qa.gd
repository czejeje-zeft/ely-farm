extends "res://estate_integrated_a124_farm_life_review.gd"
## Source-only R5 renderer observation. No actual source material, sky or exposure modification.
var out:String
var m:AnimalA21Manager
var qa_cam:Camera3D
var baseline_agents:Array
var baseline_ledger:Dictionary
var baseline_herd:Dictionary
var baseline_ids:Array
var pen_center:Vector3
var rows:Array=[]
var calibration:Dictionary={}
func _ready()->void:
 GameState.resume_requested=false
 GameState.quality=0;GameState.render_quality=0;GameState.adaptive_resolution=false
 await super._ready()
 call_deferred("review")
func hash_variant(value:Variant)->String:
 var ctx:=HashingContext.new();ctx.start(HashingContext.HASH_SHA256)
 ctx.update(var_to_bytes(value));return ctx.finish().hex_encode()
func tex(t:Texture2D)->Dictionary:
 assert(t!=null);var i:=t.get_image();assert(i and not i.is_empty())
 var ctx:=HashingContext.new();ctx.start(HashingContext.HASH_SHA256);ctx.update(i.get_data())
 var raw:=ctx.finish().hex_encode()
 var format:int=i.get_format();var mip:int=i.get_mipmap_count()
 if i.is_compressed():assert(i.decompress()==OK)
 ctx.start(HashingContext.HASH_SHA256);ctx.update(i.get_data())
 return {"path":t.resource_path,"width":i.get_width(),"height":i.get_height(),"format":format,"mips":mip,"encoded_sha256":raw,"decoded_sha256":ctx.finish().hex_encode()}
func same_layout(a:Dictionary,b:Dictionary)->bool:
 return a.width==b.width and a.height==b.height and a.format==b.format and a.mips==b.mips
func mesh_node(n:Node)->MeshInstance3D:
 var nodes:=n.find_children("*","MeshInstance3D",true,false);assert(nodes.size()==1)
 return nodes[0] as MeshInstance3D
func pen_receipt()->String:
 var rows:Array=[]
 for node in geometry.find_children("*","Node3D",true,false):
  if m==node or m.is_ancestor_of(node):continue
  if Vector2(node.global_position.x-pen_center.x,node.global_position.z-pen_center.z).length()>30.:continue
  if node is MeshInstance3D:
   var mi:=node as MeshInstance3D
   if mi.mesh:
    var materials:Array=[]
    for i in range(mi.mesh.get_surface_count()):
     var mat:=mi.get_active_material(i);materials.append(mat.get_instance_id() if mat else 0)
    rows.append([str(mi.get_path()),mi.get_instance_id(),mi.global_transform,mi.mesh.get_instance_id(),mi.visible,materials])
  elif node is CollisionShape3D:
   var sh:=node as CollisionShape3D
   rows.append([str(sh.get_path()),sh.get_instance_id(),sh.global_transform,sh.shape.get_instance_id() if sh.shape else 0,sh.disabled])
 assert(not rows.is_empty())
 return hash_variant(rows)
func stable_state()->Dictionary:
 assert(m.agents==baseline_agents and m.herd.animals==baseline_herd)
 assert(shared_runtime.state()==baseline_ledger and not shared_runtime.livestock_arrived)
 var ids:Array=[]
 for a in m.agents:ids.append(a.id)
 assert(ids==baseline_ids and ids.filter(func(id):return str(id).begins_with("dorper-")).size()==24)
 var near_rows:Array=[];var far_rows:Array=[]
 for id in m.visual_nodes.keys():
  var v:Dictionary=m.visual_nodes[id];var n:Node3D=v.node
  var bodies:Array=[]
  for body in n.find_children("*","PhysicsBody3D",true,false):
   var shape_rows:Array=[]
   for sh in body.find_children("*","CollisionShape3D",true,false):shape_rows.append([sh.get_instance_id(),sh.global_transform,sh.shape.get_instance_id(),sh.disabled])
   bodies.append([body.get_instance_id(),body.global_transform,body.collision_layer,body.collision_mask,shape_rows])
  near_rows.append([id,v.lod,n.get_instance_id(),n.global_transform,v.animation.current_animation,v.animation.current_animation_position,hash_variant(mesh_node(n).mesh.surface_get_arrays(0)),bodies])
 for k in m.far_batches:
  var mm:MultiMesh=m.far_batches[k];var ts:Array=[]
  for i in range(mm.visible_instance_count):ts.append(mm.get_instance_transform(i))
  far_rows.append([k,mm.get_instance_id(),mm.mesh.get_instance_id(),hash_variant(mm.mesh.surface_get_arrays(0)),mm.instance_count,mm.visible_instance_count,ts])
 assert(m.near_current+m.far_current+m.culled_current==206)
 return {"agents":hash_variant(m.agents),"ledger":hash_variant(shared_runtime.state()),"herd":hash_variant(m.herd.animals),"near":hash_variant(near_rows),"far":hash_variant(far_rows),"counts":[m.near_current,m.far_current,m.culled_current],"pen_geometry_and_colliders":pen_receipt(),"camera":qa_cam.global_transform,"clock":simulation_climate.clock.state(),"weather":simulation_climate.sample()}
func capture(tag:String)->void:
 for i in range(4):await RenderingServer.frame_post_draw
 var img:=get_viewport().get_texture().get_image();assert(img.save_png(out.path_join(tag+".png"))==OK)
 print("LIVESTOCK_LIGHT_ACTUAL_CAPTURE ",tag)
func stage_pose()->void:
 m.focus_override=false;m.update_visuals(true)
 for i in range(3):await get_tree().physics_frame
 for v in m.visual_nodes.values():
  var ap:AnimationPlayer=v.animation;ap.speed_scale=0.;ap.advance(0.)
  var sk:Skeleton3D=v.node.find_children("*","Skeleton3D",true,false)[0];sk.force_update_all_bone_transforms()
func inspect_value(v:Variant)->Variant:
 if v is Color:return [v.r,v.g,v.b,v.a]
 if v is Vector3:return [v.x,v.y,v.z]
 if v is Vector2:return [v.x,v.y]
 if v is Resource:return {"class":v.get_class(),"path":v.resource_path,"instance_id":v.get_instance_id()}
 if typeof(v) in [TYPE_NIL,TYPE_BOOL,TYPE_INT,TYPE_FLOAT,TYPE_STRING,TYPE_STRING_NAME]:return v
 return str(v)
func props(obj:Object,keys:Array)->Dictionary:
 if obj==null:return {"null":true}
 var actual:Dictionary={};var known:Dictionary={}
 for p in obj.get_property_list():known[str(p.name)]=true
 for k in keys:
  if known.has(k):actual[k]=inspect_value(obj.get(k))
  else:actual[k]={"not_exposed":true}
 return actual
func env_readback(target:Vector3,mesh:MeshInstance3D)->Dictionary:
 var env:Environment=qa_cam.environment if qa_cam.environment else get_world_3d().environment
 assert(env==geometry.world_environment and qa_cam.environment==null)
 var e:=props(env,["background_mode","background_energy_multiplier","background_intensity","ambient_light_source","ambient_light_color","ambient_light_energy","ambient_light_sky_contribution","reflected_light_source","tonemap_mode","tonemap_exposure","tonemap_white","tonemap_agx_white","tonemap_agx_contrast","adjustment_enabled","adjustment_brightness","adjustment_contrast","adjustment_saturation","adjustment_color_correction","fog_enabled","fog_density","fog_light_color","fog_sky_affect","glow_enabled","ssao_enabled","ssil_enabled","sky"])
 assert(env.sky and env.sky.sky_material is ShaderMaterial)
 var sky:=env.sky.sky_material as ShaderMaterial;var sky_params:Dictionary={}
 for u in sky.shader.get_shader_uniform_list():sky_params[str(u.name)]=inspect_value(sky.get_shader_parameter(u.name))
 var lrows:Array=[];var prows:Array=[];var all_lights:=find_children("*","Light3D",true,false)
 for l in all_lights:
  var relevant:bool=l is DirectionalLight3D
  if l is OmniLight3D:relevant=l.global_position.distance_to(target)<=l.omni_range+2.
  if l is SpotLight3D:relevant=l.global_position.distance_to(target)<=l.spot_range+2.
  if not relevant:continue
  lrows.append({"path":str(l.get_path()),"type":l.get_class(),"visible":l.is_visible_in_tree(),"transform":str(l.global_transform),"distance":l.global_position.distance_to(target),"layer_match":bool(l.light_cull_mask&mesh.layers),"properties":props(l,["light_energy","light_intensity_lumens","light_intensity_lux","light_color","light_temperature","light_specular","light_negative","light_cull_mask","light_bake_mode","shadow_enabled","omni_range","omni_attenuation","spot_range","spot_angle","spot_attenuation","spot_angle_attenuation","directional_shadow_max_distance","light_angular_distance"])})
 for pr in find_children("*","ReflectionProbe",true,false):
  var pos:Vector3=pr.to_local(target)
  prows.append({"path":str(pr.get_path()),"transform":str(pr.global_transform),"visible":pr.is_visible_in_tree(),"target_inside_box":absf(pos.x)<=pr.size.x*.5 and absf(pos.y)<=pr.size.y*.5 and absf(pos.z)<=pr.size.z*.5,"properties":props(pr,["size","origin_offset","intensity","max_distance","box_projection","interior","enable_shadows","update_mode","cull_mask","ambient_mode","ambient_color","ambient_color_energy"])})
 var world_attrs:Variant=null
 for prop in get_world_3d().get_property_list():
  if prop.name==&"camera_attributes":world_attrs=get_world_3d().get("camera_attributes");break
 return {"renderer":RenderingServer.get_current_rendering_method(),"engine":Engine.get_version_info(),"physical_light_units":ProjectSettings.get_setting("rendering/lights_and_shadows/use_physical_light_units",false),"environment_id":env.get_instance_id(),"environment":e,"camera":props(qa_cam,["fov","near","far","projection","attributes","environment","cull_mask","keep_aspect"]),"camera_transform":str(qa_cam.global_transform),"camera_attributes":props(qa_cam.attributes,["exposure_multiplier","exposure_sensitivity","auto_exposure_enabled","auto_exposure_scale","frustum_aperture","exposure_aperture","exposure_shutter_speed"]),"world_camera_attributes":props(world_attrs,["exposure_multiplier","exposure_sensitivity","auto_exposure_enabled","auto_exposure_scale","frustum_aperture","exposure_aperture","exposure_shutter_speed"]),"viewport":props(get_viewport(),["use_hdr_2d","scaling_3d_scale","msaa_3d","screen_space_aa"]),"sky_shader":sky.shader.resource_path,"sky_shader_sha256":sky.shader.code.sha256_text(),"sky_parameters":sky_params,"sky_resource":props(env.sky,["radiance_size","process_mode"]),"all_scene_light_count":all_lights.size(),"local_or_directional_lights":lrows,"reflection_probes":prows,"actual_solar_binding":inspect_value(climate_director.get("celestial_binding110").last),"clock":simulation_climate.clock.state(),"weather":simulation_climate.sample()}
func material_readback(mat:StandardMaterial3D,tag:String)->Dictionary:
 assert(mat and mat.shading_mode!=BaseMaterial3D.SHADING_MODE_UNSHADED)
 var p:=props(mat,["albedo_color","metallic","metallic_specular","roughness","normal_enabled","normal_scale","ao_enabled","ao_light_affect","emission_enabled","emission","emission_energy_multiplier","diffuse_mode","specular_mode","shading_mode","vertex_color_use_as_albedo","vertex_color_is_srgb","uv1_scale","uv1_offset","uv1_triplanar","texture_filter","transparency","cull_mode","roughness_texture_channel","metallic_texture_channel","ao_texture_channel","disable_receive_shadows","disable_ambient_light","disable_fog","albedo_texture_force_srgb"])
 var maps:Dictionary={}
 for k in ["albedo_texture","normal_texture","roughness_texture","metallic_texture","ao_texture","emission_texture"]:
  var t:Texture2D=mat.get(k)
  if not t:maps[k]={"absent":true};continue
  var r:=tex(t);var i:=t.get_image()
  if i.is_compressed():assert(i.decompress()==OK)
  i.clear_mipmaps()
  var name:String=tag+"-"+str(k)+"-decoded.png";assert(i.save_png(out.path_join(name))==OK)
  r["decoded_base_png"]=name;r["resource_id"]=t.get_instance_id();r["raw_source_sha256"]=FileAccess.get_sha256(t.resource_path) if FileAccess.file_exists(t.resource_path) else "";maps[k]=r
 assert(not maps.albedo_texture.has("absent"))
 return {"id":mat.get_instance_id(),"path":mat.resource_path,"properties":p,"maps":maps}
func identical_material_except_shading(source:StandardMaterial3D,duplicate:StandardMaterial3D)->Dictionary:
 var names:Array=[]
 for p in source.get_property_list():
  var name:String=str(p.name)
  if not (int(p.usage)&PROPERTY_USAGE_STORAGE):continue
  if name in ["shading_mode","resource_local_to_scene","resource_name","resource_path","resource_scene_unique_id","script"]:continue
  assert(source.get(name)==duplicate.get(name),"local duplicate property mismatch "+name)
  names.append(name)
 assert(duplicate.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED and source.shading_mode!=duplicate.shading_mode)
 return {"exact_other_storage_properties":names.size(),"names":names,"only_changed_property":"shading_mode"}
func owner_marker(node:MeshInstance3D,enabled:bool)->void:
 if enabled:
  var marker:=StandardMaterial3D.new();marker.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;marker.albedo_color=Color(1.,0.,1.)
  node.set_surface_override_material(0,marker)
 else:node.set_surface_override_material(0,null)
func capture_image()->Image:
 for i in range(4):await RenderingServer.frame_post_draw
 return get_viewport().get_texture().get_image()
func marker_count(im:Image)->Dictionary:
 var count:=0;var central:=0
 for y in range(im.get_height()):
  for x in range(im.get_width()):
   var c:=im.get_pixel(x,y)
   if c.r8>200 and c.g8<70 and c.b8>200:
    count+=1
    if x>im.get_width()*.2 and x<im.get_width()*.8 and y>im.get_height()*.1 and y<im.get_height()*.9:central+=1
 return {"count":count,"central":central}
func choose_view(a:Dictionary,target:Vector3,distance:float)->Dictionary:
 var attempts:Array=[]
 var height:float=1.56 if a.species=="cow" else 1.1
 for angle in [1.2,-1.2,1.65,-1.65,.70,-.70,2.2,-2.2,0.3,-0.3]:
  var rise:float=height-target.y;var rad:=sqrt(distance*distance-rise*rise)
  var dir:=float(a.heading)+float(angle)
  qa_cam.global_position=target+Vector3(sin(dir)*rad,rise,cos(dir)*rad);qa_cam.look_at(target,Vector3.UP)
  await stage_pose()
  if not m.visual_nodes.has(a.id) or m.visual_nodes[a.id].lod!=0:
   attempts.append({"angle":angle,"reason":"target LOD0 absent","camera":str(qa_cam.global_transform)});continue
  var node:=mesh_node(m.visual_nodes[a.id].node)
  assert(node.get_surface_override_material(0)==null and node.mesh.get_surface_count()==1)
  owner_marker(node,true);var im:=await capture_image();var mask:=marker_count(im);owner_marker(node,false)
  attempts.append({"angle":angle,"mask":mask,"camera":str(qa_cam.global_transform)})
  if mask.count>=5000 and mask.central>=mask.count*.8:
   assert(im.save_png(out.path_join(str(a.species)+"-owner-marker.png"))==OK)
   return {"ok":true,"attempts":attempts,"node":node,"mask":mask}
 return {"ok":false,"attempts":attempts}
func neutral_calibration()->Dictionary:
 # Temporary source-camera-adjacent visual-only cards, no source owner modification.
 # Texture bytes encode 18/50/90% linear reflectance to sRGB8 explicitly.
 var holder:=Node3D.new();holder.name="QAOnlyNeutralCards";add_child(holder)
 holder.global_transform=qa_cam.global_transform
 var markers:Array[StandardMaterial3D]=[];var originals:Array[StandardMaterial3D]=[];var meshes:Array[MeshInstance3D]=[]
 var r:Array=[]
 var vals:Array=[.18,.50,.90];var codes:Array=[118,188,243];var marks:Array=[Color(1.,0.,1.),Color(0.,1.,1.),Color(1.,.08,0.)]
 for i in range(3):
  var mi:=MeshInstance3D.new();var q:=QuadMesh.new();q.size=Vector2(.16,.16);mi.mesh=q
  mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;mi.gi_mode=GeometryInstance3D.GI_MODE_DISABLED;holder.add_child(mi)
  mi.position=Vector3(-1.03+i*.19,-.54,-1.50)
  var img:=Image.create(4,4,false,Image.FORMAT_RGB8);var code:=float(codes[i])/255.;img.fill(Color(code,code,code))
  var t:=ImageTexture.create_from_image(img);var mat:=StandardMaterial3D.new();mat.albedo_texture=t;mat.albedo_color=Color.WHITE;mat.roughness=1.;mat.metallic=0.;mat.metallic_specular=0.;mat.diffuse_mode=BaseMaterial3D.DIFFUSE_LAMBERT
  originals.append(mat);meshes.append(mi)
  var mark:=StandardMaterial3D.new();mark.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mark.albedo_color=marks[i];markers.append(mark);mi.material_override=mark
  r.append({"linear_reflectance_nominal":vals[i],"srgb8":codes[i],"texture":tex(t),"center_world":str(mi.global_position),"plane_normal_world":str(mi.global_basis.z)})
 var im:=await capture_image();assert(im.save_png(out.path_join("neutral-owner-markers.png"))==OK)
 for i in range(3):meshes[i].material_override=originals[i]
 await capture("neutral-lit")
 for i in range(3):
  var u:=originals[i].duplicate() as StandardMaterial3D;u.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;meshes[i].material_override=u
 await capture("neutral-unshaded")
 holder.free();await capture("neutral-removed")
 return {"cards":r,"no_physics_or_shadows":true,"all_source_scene_unchanged":true,"scope":"camera-local constant diffuse reference only; not calibrated field radiometric measurement"}
func review()->void:
 out=OS.get_environment("ELY_LIVESTOCK_LIGHT_OUT");assert(not out.is_empty() and DisplayServer.get_name()!="headless")
 DirAccess.make_dir_recursive_absolute(out)
 assert(simulation_fault.is_empty() and source_ready8 and source_ready12 and not shared_runtime.livestock_arrived)
 assert(home.house.facade_a55_proof().all_wall_surfaces_exact_material and lights_a55.fixture_count==45)
 m=geometry.animals;assert(m==living and m.agents.size()==206 and not m.active and not m.visible)
 baseline_agents=m.agents.duplicate(true);baseline_herd=m.herd.animals.duplicate(true)
 for a in m.agents:baseline_ids.append(a.id)
 assert(baseline_ids.filter(func(id):return str(id).begins_with("cow-")).size()==10)
 lookdev_mode=true;simulation_climate.running=false;set_process(false);set_physics_process(false)
 climate_director.process_mode=Node.PROCESS_MODE_DISABLED;lights_a55.process_mode=Node.PROCESS_MODE_DISABLED
 player.set_pov(false);player.set_control(false)
 var st:Dictionary=simulation_climate.clock.state();st.elapsed_game_ms=12483000000;st.fractional_game_ms=0.;st.paused=true
 assert(simulation_climate.clock.restore(st));simulation_climate._sync();climate_director.apply_sample();geometry.update_weather_appearance(simulation_climate.sample());apply_a55_sample(simulation_climate.sample())
 baseline_ledger=shared_runtime.state().duplicate(true)
 m.set_process(false);m.set_physics_process(false);assert(m.has_method("ensure_original_visuals"))
 m.call("ensure_original_visuals");assert(m.far_batches.size()==48 and m.near_scene_cache.size()==12)
 m.visible=true;m.active=true
 qa_cam=Camera3D.new();qa_cam.fov=60.;add_child(qa_cam);qa_cam.current=true
 get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_DISABLED
 get_tree().paused=true
 for species in ["cow","dorper"]:
  var a:Dictionary={}
  for item in m.agents:
   if item.id==species+"-001":a=item;break
  assert(not a.is_empty())
  var target:=m.to_global(Vector3(a.position.x,.78 if species=="cow" else .51,a.position.y))
  pen_center=target
  var chosen:=await choose_view(a,target,3.2 if species=="cow" else 2.4)
  assert(chosen.ok,"actual source owner visibly occluded "+species)
  var node:MeshInstance3D=chosen.node;chosen.erase("node")
  var mat:=node.get_active_material(0) as StandardMaterial3D;assert(mat and node.get_surface_override_material(0)==null)
  var before:=stable_state();var world_before:=env_readback(target,node)
  var material:=material_readback(mat,species)
  await capture(species+"-source-lit")
  var u:=mat.duplicate() as StandardMaterial3D;u.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  assert(u.albedo_texture==mat.albedo_texture and u.albedo_color==mat.albedo_color and u.normal_texture==mat.normal_texture and u.roughness_texture==mat.roughness_texture and u.metallic_texture==mat.metallic_texture)
  var same_props:=identical_material_except_shading(mat,u)
  node.set_surface_override_material(0,u);assert(node.get_active_material(0)==u)
  await capture(species+"-source-unshaded")
  assert(stable_state()==before and env_readback(target,node)==world_before)
  node.set_surface_override_material(0,null);assert(node.get_active_material(0)==mat)
  await capture(species+"-source-restored")
  assert(stable_state()==before and env_readback(target,node)==world_before)
  if species=="cow":
   calibration=await neutral_calibration()
   assert(stable_state()==before and env_readback(target,node)==world_before and node.get_active_material(0)==mat)
  rows.append({"species":species,"id":a.id,"actual_lod":0,"source_owner_path":str(node.get_path()),"source_mesh_id":node.mesh.get_instance_id(),"source_geometry_hash":hash_variant(node.mesh.surface_get_arrays(0)),"source_visibility":chosen,"native_material":material,"actual_lighting":world_before,"canonical_state":before,"unshaded_only_local_duplicate":true,"local_duplicate_exactness":same_props,"source_material_restored":true})
  var f:=FileAccess.open(out.path_join("renderer-observation.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"rows":rows,"neutral_calibration":calibration,"source_arrival_still_false":not shared_runtime.livestock_arrived,"canonical_animals":baseline_ids.size(),"dorper_count":24,"cow_count":10,"source_no_global_edit":true},"  "));f.close()
 m.active=false;m.visible=false
 assert(m.agents==baseline_agents and m.herd.animals==baseline_herd and shared_runtime.state()==baseline_ledger and not shared_runtime.livestock_arrived)
 print("LIVESTOCK_RENDERER_OBSERVATION_NATIVE_PASS 10 cows 24 dorper 206 unchanged")
 get_tree().quit(0)
