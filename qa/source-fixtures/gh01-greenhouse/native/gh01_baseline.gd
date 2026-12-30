extends Node3D
## Small source fixture only. Exact A33 bay, original footprint, asset geometry and source materials.
## No full estate or gameplay integration; neutral fixed natural daylight for source visual review.
const ORIGIN:=Vector3(-125.,.04,-37.5)
var gh:GreenhouseA33Builder
var cam:Camera3D
var out:String
var start_ms:int
var failed:bool=false
var shot_rows:Array=[]
func _ready()->void:
 start_ms=Time.get_ticks_msec()
 out=OS.get_environment("ELY_GH01_OUT")
 if DisplayServer.get_name()=="headless" or "--gh01-exact-source-baseline" not in OS.get_cmdline_user_args() or out.is_empty():
  reject("explicit Native render flag/output required");return
 if DirAccess.make_dir_recursive_absolute(out)!=OK:reject("output directory");return
 call_deferred("run")
func checkpoint(tag:String)->void:print("GH01_NATIVE_CHECKPOINT ",tag," ms=",Time.get_ticks_msec()-start_ms)
func reject(reason:String)->bool:
 if failed:return false
 failed=true;printerr("GH01_NATIVE_REJECTED ",reason);get_tree().quit(1);return false
func save_receipt(name:String,value:Variant)->bool:
 var f:=FileAccess.open(out.path_join(name),FileAccess.WRITE)
 if f==null:return reject("receipt "+name)
 f.store_string(JSON.stringify(value,"\t"));f.close();return true
func mat_stamp(m:Material)->Variant:
 if m==null:return null
 if m is ShaderMaterial:
  var uniform_rows:Dictionary={}
  for row in m.shader.get_shader_uniform_list():uniform_rows[str(row.name)]=str(m.get_shader_parameter(row.name))
  return [m.get_instance_id(),m.shader.resource_path,m.shader.code.sha256_text(),uniform_rows]
 if m is StandardMaterial3D:
  return [m.get_instance_id(),str(m.albedo_color),m.roughness,m.metallic,str(m.albedo_texture),str(m.normal_texture),str(m.roughness_texture),m.transparency]
 return m.get_instance_id()
func snapshot()->Dictionary:
 var roof:Array=[];var colliders:Array=[];var visuals:Array=[];var multi:Array=[];var roof_tris:int=0
 for item in gh.find_children("*","MeshInstance3D",true,false):
  var v:=item as MeshInstance3D
  if v.mesh==null:continue
  var mats:Array=[]
  for si in range(v.mesh.get_surface_count()):
   var m:Material=v.mesh.surface_get_material(si)
   mats.append(mat_stamp(m))
   if m==gh.film:
    var arr:Array=v.mesh.surface_get_arrays(si)
    var ids:PackedInt32Array=arr[Mesh.ARRAY_INDEX];var pts:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
    roof_tris+=int((ids.size() if not ids.is_empty() else pts.size())/3)
    roof.append([str(v.get_path()),str(v.global_transform),v.mesh.get_instance_id(),var_to_bytes(arr).hex_encode().sha256_text()])
  visuals.append([str(v.get_path()),str(v.global_transform),v.mesh.get_instance_id(),v.visible,v.layers,v.cast_shadow,mat_stamp(v.material_override),mats])
 for item in gh.find_children("*","CollisionShape3D",true,false):
  var c:=item as CollisionShape3D
  colliders.append([str(c.get_path()),str(c.global_transform),c.disabled,c.shape.get_instance_id() if c.shape else 0])
 for item in gh.find_children("*","MultiMeshInstance3D",true,false):
  var v:=item as MultiMeshInstance3D;var mm:MultiMesh=v.multimesh
  if mm==null:continue
  var mats:Array=[]
  for si in range(mm.mesh.get_surface_count()):mats.append(mat_stamp(mm.mesh.surface_get_material(si)))
  multi.append([str(v.get_path()),str(v.global_transform),mm.get_instance_id(),mm.mesh.get_instance_id(),mm.instance_count,v.visible,v.visibility_range_begin,v.visibility_range_end,var_to_bytes(mm.buffer).hex_encode().sha256_text(),mats])
 return {"actual_a33_bay":true,"bay_index":gh.bay_index,"position":str(gh.global_position),"source_dims_m":[10,25],"plant_instances":gh.plant_instances,"plant_batches":gh.plant_batches,"beds":gh.beds.duplicate(true),"greenhouse_state":gh.snapshot(),"roof_count":roof.size(),"roof_triangles":roof_tris,"source_roof_geometry_sha":JSON.stringify(roof).sha256_text(),"source_roof_material":mat_stamp(gh.film),"collider_count":colliders.size(),"source_collider_sha":JSON.stringify(colliders).sha256_text(),"source_visual_count":visuals.size(),"source_visual_sha":JSON.stringify(visuals).sha256_text(),"source_multimesh_count":multi.size(),"source_multimesh_sha":JSON.stringify(multi).sha256_text()}
func settle_frames(count:int,deadline_ms:int)->bool:
 var frames:Array[int]=[0]
 var cb:=func():frames[0]+=1
 RenderingServer.frame_post_draw.connect(cb)
 var deadline:int=Time.get_ticks_msec()+deadline_ms
 while frames[0]<count:
  await get_tree().process_frame
  if Time.get_ticks_msec()>deadline:
   RenderingServer.frame_post_draw.disconnect(cb);return reject("native raster timeout")
 RenderingServer.frame_post_draw.disconnect(cb);return true
func make_lab()->void:
 var environment:=Environment.new();environment.background_mode=Environment.BG_SKY
 var sky:=Sky.new();var p:=ProceduralSkyMaterial.new()
 p.sky_top_color=Color("#7398bf");p.sky_horizon_color=Color("#d5e2e8");p.ground_bottom_color=Color("#64665a");p.ground_horizon_color=Color("#a8b0a1")
 sky.sky_material=p;environment.sky=sky;environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;environment.ambient_light_color=Color("#d4e1eb");environment.ambient_light_energy=.60
 var world:=WorldEnvironment.new();world.environment=environment;add_child(world)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-52.,-37.,0.);sun.light_color=Color("#fff1dc");sun.light_energy=1.15;sun.shadow_enabled=true;sun.directional_shadow_max_distance=60.;add_child(sun)
 # Fixture ground only: existing R5 turf source, no invented landscape or new material asset.
 var ground:=MeshInstance3D.new();var mesh:=PlaneMesh.new();mesh.size=Vector2(40,40);ground.mesh=mesh;ground.position=ORIGIN+Vector3(0,-.04,0)
 var mat:=StandardMaterial3D.new();mat.albedo_color=Color("#a1aa8c");mat.albedo_texture=load("res://assets/generated/terrain/lawn_v5_diff.jpg");mat.normal_enabled=true;mat.normal_texture=load("res://assets/generated/terrain/lawn_v5_normal.jpg");mat.normal_scale=.45;mat.uv1_triplanar=true;mat.uv1_world_triplanar=true;mat.uv1_scale=Vector3.ONE*.62;mat.roughness=.92;ground.material_override=mat;add_child(ground)
 cam=Camera3D.new();cam.fov=54.;cam.near=.04;cam.far=120.;add_child(cam);cam.make_current()
func capture(name:String,pos:Vector3,target:Vector3,reference:Dictionary)->bool:
 cam.global_position=ORIGIN+pos;cam.look_at(ORIGIN+target)
 checkpoint("camera "+name)
 if not await settle_frames(2,90000):return false
 var pre:Dictionary=snapshot()
 if pre!=reference:
  save_receipt(name+"-pre-mismatch.json",{"expected":reference,"observed":pre});return reject("source protected pre-shot "+name)
 var pose:=str(cam.global_transform)
 var image:Image=get_viewport().get_texture().get_image()
 if image==null or image.is_empty() or image.get_size()!=Vector2i(1280,720):return reject("image dimensions "+name)
 if image.save_png(out.path_join(name+"-original.png"))!=OK:return reject("PNG write "+name)
 var post:Dictionary=snapshot()
 if post!=reference:
  save_receipt(name+"-post-mismatch.json",{"expected":reference,"observed":post});return reject("source protected post-shot "+name)
 shot_rows.append({"name":name,"pose":pose,"source_snapshot_exact":true,"native_viewport":[1280,720],"draw_calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)})
 if not save_receipt("capture-progress.json",shot_rows):return false
 checkpoint("captured "+name);return true
func run()->void:
 get_window().size=Vector2i(1280,720);get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_2X;Engine.max_fps=10
 make_lab()
 gh=GreenhouseA33Builder.new();gh.name="ExactR5GreenhouseBay01";gh.estate_mode=true;gh.bay_index=0;gh.position=ORIGIN;add_child(gh)
 checkpoint("source A33 build begin")
 gh.build(true)
 # No gameplay state transitions in this small fixture. Freeze passive source
 # moisture ticking before the first rendered frame, while retaining all original state/physics.
 gh.set_process(false);gh.valve.set_physics_process(false);gh.door_front.set_physics_process(false);gh.door_back.set_physics_process(false)
 cam.global_position=ORIGIN+Vector3(9.7,3.2,17.7);cam.look_at(ORIGIN+Vector3(0,2.,4.5))
 checkpoint("source A33 build complete")
 if not await settle_frames(3,90000):return
 var reference:Dictionary=snapshot()
 if not save_receipt("source-before.json",reference):return
 if reference.position!=str(ORIGIN) or reference.plant_instances!=243 or reference.beds.size()!=4 or reference.roof_count!=20 or reference.roof_triangles!=1280 or reference.source_roof_material[1]!="res://greenhouse_a16_film.gdshader":
  reject("exact source 243 plants / 4 beds / 20 roof meshes / 1280 tris");return
 if reference.greenhouse_state.front.open or reference.greenhouse_state.rear.open or reference.greenhouse_state.valve.active or reference.greenhouse_state.harvest.harvested:
  reject("initial source interaction state");return
 if not await capture("exterior",Vector3(9.7,3.2,17.7),Vector3(0,2.,4.5),reference):return
 if not await capture("eave-close",Vector3(6.35,3.55,1.65),Vector3(4.4,2.75,0.50),reference):return
 if not save_receipt("proof.json",{"source_only":true,"actual_exact_a33_builder":true,"native_raster":true,"neutral_fixture_lighting_not_estate_sky":true,"actual_full_estate":false,"production_modified":false,"physical_android":false,"source_reference":reference,"shots":shot_rows,"visual_acceptance":false}):return
 print("GH01_EXACT_A33_SOURCE_NATIVE_BASELINE_TWO_VIEWS_REVIEW_REQUIRED");get_tree().quit(0)
