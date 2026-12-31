extends SceneTree
var scene:Node3D
var vp:SubViewport
var camera:Camera3D
var near_tree:Node3D
var detail_tree:Node3D
var owner:Node3D
var env:WorldEnvironment
var sun:DirectionalLight3D
const OWNER_WORLD:=Vector3(-78.,-.07,-75.)
const OWNER_YAW:=11.34
const CAMERA_RAY:=Vector3(8.55948,0.,-2.75)
const WEATHER:Dictionary={"dry":{"ambient":.370000004768372,"energy":.622542321681976,"sun":Vector3(.039038,.932437,-.359218),"cloud":.135,"rain":0.,"label":"2027-05-25 11:30 WIB"},"wet":{"ambient":.349967,"energy":.01657145,"sun":Vector3(-.740467,.620061,-.259293),"cloud":.94,"rain":.451188363905974,"label":"2027-05-01 15:00 WIB"}}
var shadow_tree:Node3D
var proof:Array=[]
var visual_leaf_mats:Array[StandardMaterial3D]=[]
var source_leaf_textures:Array[Texture2D]=[]
var candidate_leaf_texture:Texture2D
var shadow_leaf_mats:Array[StandardMaterial3D]=[]
var shadow_leaf_textures:Array[Texture2D]=[]
const ROOT:=Vector3(-.0219199657440186,-.0170117188245058,-.00913861393928528)
const HEIGHT:=3.4039933681488
func _initialize()->void:
 call_deferred("run")
func attach(which:String,cast_only:bool=false)->Node3D:
 var packed:=load("res://assets/island_tree_02-"+which+".glb") as PackedScene
 assert(packed!=null)
 var n:=packed.instantiate() as Node3D
 owner.add_child(n)
 n.scale=Vector3.ONE*5.5/HEIGHT
 n.position=-ROOT*5.5/HEIGHT
 var tris:int=0
 for o in n.find_children("*","MeshInstance3D",true,false):
  o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if cast_only else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  for i in range(o.mesh.get_surface_count()):
   tris+=o.mesh.surface_get_array_index_len(i)/3
   var mat:=o.mesh.surface_get_material(i) as StandardMaterial3D
   assert(mat!=null)
   mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
   if mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
    mat.alpha_antialiasing_mode=BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
    mat.alpha_antialiasing_edge=.2
    mat.backlight_enabled=true
    mat.backlight=Color(.12,.20,.09)
    if not cast_only:
     visual_leaf_mats.append(mat)
     source_leaf_textures.append(mat.albedo_texture)
    else:
     shadow_leaf_mats.append(mat)
     shadow_leaf_textures.append(mat.albedo_texture)
   if not cast_only:
    var a:=mat.albedo_texture
    var img:=a.get_image()
    proof.append({"model":which,"material":mat.resource_name,"triangles":o.mesh.surface_get_array_index_len(i)/3,"texture":a.resource_path,"native_format":str(img.get_format()),"size":[img.get_width(),img.get_height()],"mips":img.get_mipmap_count(),"bytes":img.get_data_size(),"transparency":mat.transparency,"alpha_scissor":mat.alpha_scissor_threshold,"aa":mat.alpha_antialiasing_mode,"edge":mat.alpha_antialiasing_edge,"albedo":str(mat.albedo_color),"backlight":str(mat.backlight),"roughness":mat.roughness})
 n.set_meta("triangles",tris)
 return n
func capture(mode:String,weather:String,distance:float,candidate:bool,restored:bool=false)->void:
 var w:Dictionary=WEATHER[weather]
 env.environment.ambient_light_energy=w.ambient
 sun.light_energy=w.energy
 sun.look_at_from_position(w.sun,Vector3.ZERO)
 for j in range(visual_leaf_mats.size()):
  visual_leaf_mats[j].albedo_texture=candidate_leaf_texture if candidate else source_leaf_textures[j]
  assert(visual_leaf_mats[j].alpha_scissor_threshold>.3399 and visual_leaf_mats[j].alpha_scissor_threshold<.3401)
  assert(visual_leaf_mats[j].alpha_antialiasing_mode==BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE)
 for j in range(shadow_leaf_mats.size()):assert(shadow_leaf_mats[j].albedo_texture==shadow_leaf_textures[j])
 near_tree.visible=mode=="eco"
 detail_tree.visible=mode=="detail"
 vp.msaa_3d=Viewport.MSAA_DISABLED
 camera.position=CAMERA_RAY.normalized()*distance+Vector3.UP*1.616868
 camera.look_at(Vector3(0,2.75,0))
 var t0:=Time.get_ticks_msec()
 for i in range(4): await RenderingServer.frame_post_draw
 var img:=vp.get_texture().get_image()
 assert(img.get_size()==Vector2i(1280,700))
 var name:="res://out/"+weather+"-"+mode+"-d"+str(int(distance))+("-restore" if restored else ("-dilation" if candidate else "-original"))+".png"
 assert(img.save_png(name)==OK)
 proof.append({"capture":name,"candidate":candidate,"restore":restored,"weather":weather,"ambient":w.ambient,"sun_energy":w.energy,"sun_direction":str(w.sun),"model":mode,"msaa":vp.msaa_3d,"distance":distance,"camera":str(camera.global_transform),"fov":camera.fov,"size":[img.get_width(),img.get_height()],"frame_observation":4,"elapsed_ms":Time.get_ticks_msec()-t0,"geometry_triangles":near_tree.get_meta("triangles") if mode=="eco" else detail_tree.get_meta("triangles"),"shadow_triangles":shadow_tree.get_meta("triangles")})
 print("CAPTURE ",name," ",Time.get_ticks_msec()-t0)
func run()->void:
 vp=SubViewport.new()
 vp.size=Vector2i(1280,700)
 vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 vp.own_world_3d=true
 root.add_child(vp)
 scene=Node3D.new()
 vp.add_child(scene)
 owner=Node3D.new()
 owner.position=Vector3(0.,OWNER_WORLD.y,0.)
 owner.rotation.y=OWNER_YAW
 scene.add_child(owner)
 env=WorldEnvironment.new()
 env.environment=Environment.new()
 env.environment.background_mode=Environment.BG_COLOR
 env.environment.background_color=Color("#de97d5")
 env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.environment.ambient_light_color=Color("#e6e6e5")
 env.environment.ambient_light_energy=.53
 scene.add_child(env)
 sun=DirectionalLight3D.new()
 sun.light_energy=.34
 sun.light_color=Color("#f0f6f0")
 sun.shadow_enabled=true
 sun.directional_shadow_max_distance=68.
 scene.add_child(sun)
 sun.look_at_from_position(Vector3(-.740467,.620061,-.259293),Vector3.ZERO)
 camera=Camera3D.new()
 camera.fov=48.
 scene.add_child(camera)
 camera.current=true
 near_tree=attach("eco")
 detail_tree=attach("detail")
 shadow_tree=attach("shadow",true)
 assert(near_tree.get_meta("triangles")==108520)
 assert(detail_tree.get_meta("triangles")==150095)
 assert(shadow_tree.get_meta("triangles")==30165)
 if DisplayServer.get_name()=="headless":
  var f0:=FileAccess.open("res://out/headless-source-receipt.json",FileAccess.WRITE)
  f0.store_string(JSON.stringify({"source_only":true,"rendered":false,"records":proof},"  "))
  f0.close()
  print("TREE_SOURCE_HEADLESS_RECEIPT_ONLY")
  quit(0)
  return
 var plane:=MeshInstance3D.new()
 var mesh:=PlaneMesh.new()
 mesh.size=Vector2(30,30)
 plane.mesh=mesh
 var mat:=StandardMaterial3D.new()
 mat.albedo_color=Color("#827a67");mat.roughness=1.
 plane.material_override=mat
 scene.add_child(plane)
 candidate_leaf_texture=load("res://assets/island_tree_02-leaves-edge128-alphaexact.png") as Texture2D
 assert(candidate_leaf_texture!=null and visual_leaf_mats.size()==2)
 for weather in ["dry","wet"]:
  for d in [9.,16.]:
   for m in ["eco","detail"]:
    for candidate in [false,true]:
     await capture(m,weather,d,candidate)
  await capture("eco",weather,9.,false,true)
 for j in range(visual_leaf_mats.size()):visual_leaf_mats[j].albedo_texture=source_leaf_textures[j]
 for j in range(shadow_leaf_mats.size()):assert(shadow_leaf_mats[j].albedo_texture==shadow_leaf_textures[j])
 var f:=FileAccess.open("res://out/proof.json",FileAccess.WRITE)
 f.store_string(JSON.stringify({"source_only":true,"rendering_method":RenderingServer.get_current_rendering_method(),"adapter":RenderingServer.get_video_adapter_name(),"same_lighting_per_weather":true,"owner_world":str(OWNER_WORLD),"owner_yaw_rad":OWNER_YAW,"fixture_origin_shift":"XZ translated; actual wet camera ray; fitted view to crown","actual_estate":false,"source_restored":true,"shadow_original_texture_all":true,"lighting_note":"Exact recorded direct/ambient scalar, source sunlight direction and daytime color; uniform diagnostic sky + ambient color instead of HDR estate/IBL; no tree wetness material override","records":proof},"  "))
 f.close()
 print("TREE_DETAIL_SOURCE_COVERAGE_COMPLETE")
 quit(0)
