extends Node3D
# Native isolated source only. Never loaded by gameplay.
var receipt:Dictionary
var env:Environment
var sun:DirectionalLight3D
var cam:Camera3D
var out:String
var mode:String
var nodes:Dictionary={}
var receipts:Array=[]
func _ready()->void:
 call_deferred("run")
func sha(v:Variant)->String:
 var ctx:=HashingContext.new();ctx.start(HashingContext.HASH_SHA256);ctx.update(var_to_bytes(v));return ctx.finish().hex_encode()
func bytes_sha(v:PackedByteArray)->String:
 var ctx:=HashingContext.new();ctx.start(HashingContext.HASH_SHA256);ctx.update(v);return ctx.finish().hex_encode()
func color(v:Array)->Color:return Color(v[0],v[1],v[2],v[3])
func vec(v:Array)->Vector3:return Vector3(v[0],v[1],v[2])
func same(a:Variant,b:Variant)->bool:
 if a is Color:return a.is_equal_approx(color(b))
 if a is Vector3:return a.is_equal_approx(vec(b))
 if a is float:return is_equal_approx(a,float(b))
 if a is bool:return a==b
 if a is int:return a==int(b)
 return a==b
func texture_receipt(t:Texture2D)->Dictionary:
 assert(t);var im:=t.get_image();assert(im and not im.is_empty())
 var info:Dictionary={"path":t.resource_path,"width":im.get_width(),"height":im.get_height(),"format":im.get_format(),"mips":im.get_mipmap_count(),"encoded_sha256":bytes_sha(im.get_data()),"raw_source_sha256":FileAccess.get_sha256(t.resource_path)}
 if im.is_compressed():
  im=im.duplicate() as Image;assert(im.decompress()==OK)
 info["decoded_sha256"]=bytes_sha(im.get_data())
 return info
func inspect_original(node:MeshInstance3D,tag:String)->Dictionary:
 var row:Dictionary=receipt.rows[tag]
 var geom:=sha(node.mesh.surface_get_arrays(0));assert(geom==row.geometry_hash,"native mesh array receipt changed "+tag)
 var mat:=node.get_active_material(0) as StandardMaterial3D;assert(mat)
 var maps:Dictionary={}
 for k in row.material.maps:
  var t:Texture2D=mat.get(k)
  if row.material.maps[k].has("absent"):assert(t==null);continue
  var info:=texture_receipt(t)
  for field in info:assert(info[field]==row.material.maps[k][field],tag+" "+k+" "+field+" got "+str(info[field])+" expected "+str(row.material.maps[k][field]))
  maps[k]=info
 for k in row.material.properties:
  assert(same(mat.get(k),row.material.properties[k]),tag+" material "+k+" drift "+str(mat.get(k))+" vs "+str(row.material.properties[k]))
 return {"native_mesh_sha256":geom,"maps":maps,"source_material_properties_match":true}
func setup_lighting()->void:
 env=Environment.new()
 var d:Dictionary=receipt.environment
 for prop in ["adjustment_brightness","adjustment_contrast","adjustment_enabled","adjustment_saturation","ambient_light_energy","ambient_light_sky_contribution","ambient_light_source","background_energy_multiplier","background_intensity","background_mode","fog_density","fog_enabled","fog_sky_affect","glow_enabled","reflected_light_source","ssao_enabled","ssil_enabled","tonemap_agx_contrast","tonemap_agx_white","tonemap_exposure","tonemap_mode","tonemap_white"]:env.set(prop,d[prop])
 env.ambient_light_color=color(d.ambient_light_color);env.fog_light_color=color(d.fog_light_color)
 var sky:=Sky.new();sky.radiance_size=receipt.sky_resource.radiance_size;sky.process_mode=receipt.sky_resource.process_mode
 var sm:=ShaderMaterial.new();sm.shader=load("res://climate_sky_a121r2_photo_candidate.gdshader");assert(sm.shader.code.sha256_text()==receipt.sky_shader_sha256)
 for key in receipt.sky_parameters:
  var val:Variant=receipt.sky_parameters[key]
  if val is Dictionary:val=load(val.path)
  elif val is Array:val=vec(val)
  sm.set_shader_parameter(key,val)
 sky.sky_material=sm;env.sky=sky
 assert(sky.radiance_size==int(receipt.sky_resource.radiance_size) and sky.process_mode==int(receipt.sky_resource.process_mode))
 var w:=WorldEnvironment.new();w.environment=env;add_child(w)
 sun=DirectionalLight3D.new();var sd:Dictionary=receipt.sun.properties
 for key in ["directional_shadow_max_distance","light_angular_distance","light_bake_mode","light_cull_mask","light_energy","light_negative","light_specular","shadow_enabled"]:sun.set(key,sd[key])
 sun.light_color=color(sd.light_color);add_child(sun);sun.look_at(-vec(receipt.sky_parameters.solar_direction),Vector3.UP)
 assert(sun.global_basis.z.is_equal_approx(vec(receipt.sky_parameters.solar_direction)))
 assert(not ProjectSettings.get_setting("rendering/lights_and_shadows/use_physical_light_units",false))
 assert(RenderingServer.get_current_rendering_method()=="gl_compatibility")
 for key in d:
  if key in ["sky","adjustment_color_correction"]:continue
  assert(same(env.get(key),d[key]),"environment mismatch "+key)
 for key in receipt.sky_parameters:
  var val:Variant=sm.get_shader_parameter(key);var want:Variant=receipt.sky_parameters[key]
  if want is Dictionary:assert(val.resource_path==want.path)
  else:assert(same(val,want),key)
func snap(tag:String)->Image:
 for i in range(4):await RenderingServer.frame_post_draw
 var img:=get_viewport().get_texture().get_image();assert(img.get_size()==Vector2i(1280,720))
 assert(img.save_png(out.path_join(tag+".png"))==OK);return img
func marker(tag:String,node:MeshInstance3D)->void:
 var m:=StandardMaterial3D.new();m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;m.albedo_color=Color(1.,0.,1.);node.set_surface_override_material(0,m)
 await snap(tag+"-marker");node.set_surface_override_material(0,null)
func neutral()->void:
 var holder:=Node3D.new();add_child(holder);holder.global_transform=cam.global_transform
 var ms:Array[MeshInstance3D]=[];var mats:Array[StandardMaterial3D]=[]
 var colors:Array=[Color(1.,0.,1.),Color(0.,1.,1.),Color(1.,.08,0.)]
 for i in range(3):
  var n:=MeshInstance3D.new();var q:=QuadMesh.new();q.size=Vector2(.16,.16);n.mesh=q;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;n.gi_mode=GeometryInstance3D.GI_MODE_DISABLED;holder.add_child(n);n.position=Vector3(-1.03+i*.19,-.54,-1.5)
  var im:=Image.create(4,4,false,Image.FORMAT_RGB8);var v:float=float([118,188,243][i])/255.;im.fill(Color(v,v,v));var mat:=StandardMaterial3D.new();mat.albedo_texture=ImageTexture.create_from_image(im);mat.albedo_color=Color.WHITE;mat.roughness=1.;mat.metallic=0.;mat.metallic_specular=0.;mat.diffuse_mode=BaseMaterial3D.DIFFUSE_LAMBERT
  var mark:=StandardMaterial3D.new();mark.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mark.albedo_color=colors[i];n.material_override=mark;ms.append(n);mats.append(mat)
 await snap("neutral-marker")
 for i in range(3):ms[i].material_override=mats[i]
 await snap("neutral-lit")
 for i in range(3):
  var mat:=mats[i].duplicate() as StandardMaterial3D;mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;ms[i].material_override=mat
 await snap("neutral-unshaded");holder.free()
func lighting(a:bool,d:bool,s:bool,split:String="")->Dictionary:
 env.ambient_light_energy=float(receipt.environment.ambient_light_energy) if a else 0.0
 sun.light_energy=float(receipt.sun.properties.light_energy) if d else 0.0
 sun.light_specular=float(receipt.sun.properties.light_specular) if s or split=="direct_spec_only" else 0.0
 env.reflected_light_source=int(receipt.environment.reflected_light_source) if s or split=="reflection_only" else Environment.REFLECTION_SOURCE_DISABLED
 return {"ambient":env.ambient_light_energy,"direct":sun.light_energy,"direct_specular":sun.light_specular,"reflection_source":env.reflected_light_source}
func run()->void:
 mode=OS.get_environment("ELY_LIVESTOCK_FACTORIAL_MODE");out=OS.get_environment("ELY_LIVESTOCK_FACTORIAL_OUT");assert(mode in ["baseline","factorial"] and not out.is_empty() and DisplayServer.get_name()!="headless")
 DirAccess.make_dir_recursive_absolute(out)
 receipt=JSON.parse_string(FileAccess.get_file_as_string("res://source-receipt.json"))
 setup_lighting()
 cam=Camera3D.new();cam.fov=60.;add_child(cam);cam.current=true;get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_DISABLED
 var sites:Array=JSON.parse_string(FileAccess.get_file_as_string("res://animal-sites.json"));assert(sites.size()==206)
 var rng:=RandomNumberGenerator.new();rng.seed=192604
 var first:Dictionary={}
 for site in sites:
  var phase:=rng.randf();var unused_timer:=rng.randf_range(.1,2.8)
  if site.type in ["cow","sheep"] and not first.has(site.type):first[site.type]={"site":site,"phase":phase,"timer":unused_timer}
 get_tree().paused=true
 for tag in ["cow","dorper"]:
  var entry:Dictionary=first["cow" if tag=="cow" else "sheep"];var site:Dictionary=entry.site
  var f:String="tevy-cow-lod0" if tag=="cow" else "rigged-dorper-sheep-lod0"
  var packed:PackedScene=load("res://assets/generated/animals-a21/"+f+".glb");var animal:=packed.instantiate() as Node3D;add_child(animal)
  var home:=Vector2(float(site.x),float(site.z))-Vector2(245,185)
  animal.global_position=Vector3(45.,.04,60.)+Vector3(home.x,0.,home.y);animal.rotation.y=site.rot
  var ap:AnimationPlayer=animal.find_children("*","AnimationPlayer",true,false)[0];ap.play("idle",.13);ap.seek(ap.get_animation("idle").length*float(entry.phase),true);ap.speed_scale=0.;ap.advance(0.)
  var skeleton:Skeleton3D=animal.find_children("*","Skeleton3D",true,false)[0];skeleton.force_update_all_bone_transforms()
  var mesh:MeshInstance3D=animal.find_children("*","MeshInstance3D",true,false)[0]
  assert(mesh.mesh.get_surface_count()==1 and mesh.get_surface_override_material(0)==null)
  var source:=inspect_original(mesh,tag)
  var target:=animal.global_position+Vector3.UP*(.78 if tag=="cow" else .51)
  var distance:float=3.2 if tag=="cow" else 2.4
  var height:float=1.56 if tag=="cow" else 1.1;var rise:float=height-target.y;var rad:=sqrt(distance*distance-rise*rise);var angle:float=float(site.rot)+1.2
  cam.global_position=target+Vector3(sin(angle)*rad,rise,cos(angle)*rad);cam.look_at(target,Vector3.UP)
  assert(str(cam.global_transform)==receipt.rows[tag].camera,"exact source camera transform differs")
  var mat:=mesh.get_active_material(0) as StandardMaterial3D
  var states:Dictionary={}
  states["111"]=lighting(true,true,true)
  await marker(tag,mesh)
  await snap(tag+"-111")
  var unlit:=mat.duplicate() as StandardMaterial3D;unlit.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  mesh.set_surface_override_material(0,unlit);await snap(tag+"-unshaded");mesh.set_surface_override_material(0,null)
  if tag=="cow":await neutral()
  if mode=="factorial":
   for a in [false,true]:
    for d in [false,true]:
     for s in [false,true]:
      var key:="%d%d%d"%[int(a),int(d),int(s)]
      if key=="111":continue
      states[key]=lighting(a,d,s);await snap(tag+"-"+key)
   states["direct_spec_only"]=lighting(true,true,false,"direct_spec_only");await snap(tag+"-direct_spec_only")
   states["reflection_only"]=lighting(true,true,false,"reflection_only");await snap(tag+"-reflection_only")
  lighting(true,true,true);await snap(tag+"-restored")
  assert(mesh.get_active_material(0)==mat and inspect_original(mesh,tag)==source)
  receipts.append({"species":tag,"source":source,"original_pose":"idle","phase":entry.phase,"anim_position":ap.current_animation_position,"camera":str(cam.global_transform),"lighting_states":states,"restore_exact_resources":true})
  animal.free()
 var f:=FileAccess.open(out.path_join("native-receipt.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"mode":mode,"rows":receipts,"engine":Engine.get_version_info(),"renderer":RenderingServer.get_current_rendering_method(),"source_only":true},"  "));f.close()
 print("LIVESTOCK_TINY_FACTORIAL_NATIVE_COMPLETE ",mode);get_tree().quit(0)
