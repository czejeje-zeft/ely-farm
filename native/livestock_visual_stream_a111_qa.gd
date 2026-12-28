extends Node3D
## Independent native rendering fixture ONLY, not S7 arrival approval.
## Compares exact original eager visual source to lazy staged resource path.
const Lazy=preload("res://animal_a21_lazy_visuals_a111_candidate.gd")
var progress_rows:Array[Dictionary]=[]
func _ready()->void:
 assert("--livestock-visual-component-qa" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless")
 call_deferred("review")
func mesh_equal(a:Mesh,b:Mesh)->bool:
 if a.get_surface_count()!=b.get_surface_count():return false
 for j in range(a.get_surface_count()):
  if a.surface_get_arrays(j)!=b.surface_get_arrays(j) or a.surface_get_material(j)!=b.surface_get_material(j):return false
 return true
func review()->void:
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-45,-40,0);add_child(sun)
 var cam:=Camera3D.new();add_child(cam);cam.position=Vector3(0,3,8);cam.current=true
 var baseline:=AnimalA21Manager.new();baseline.process_mode=Node.PROCESS_MODE_DISABLED;baseline.focus_override=true;baseline.focus=Vector3(1000,0,1000);baseline.estate_mode=true;add_child(baseline);baseline.hide()
 var t:=Time.get_ticks_msec();baseline.build(true);var eager_ms:int=Time.get_ticks_msec()-t
 baseline.active=false;assert(baseline.far_pose_count==48 and baseline.near_scene_cache.size()==12)
 var lazy:=Lazy.new();lazy.process_mode=Node.PROCESS_MODE_DISABLED;lazy.focus_override=true;lazy.focus=baseline.focus;lazy.estate_mode=true;add_child(lazy);lazy.build(true)
 assert(lazy.agents==baseline.agents and lazy.herd.animals==baseline.herd.animals)
 assert(lazy.far_batches.is_empty() and lazy.near_scene_cache.is_empty() and not lazy.visible and not lazy.active)
 var layer:=CanvasLayer.new();add_child(layer);var label:=Label.new();label.position=Vector2(16,16);layer.add_child(label)
 lazy.visual_progress.connect(func(done:int,total:int,species:String):
  assert(not lazy.active and not lazy.visible)
  label.text="Preparing original livestock models %d/%d - %s"%[done,total,species]
  progress_rows.append({"complete":done,"total":total,"species":species,"ticks_ms":Time.get_ticks_msec()})
 )
 assert(await lazy.prepare_original_visuals_staged())
 assert(lazy.far_batches.size()==48 and lazy.near_scene_cache.size()==12 and not lazy.active and not lazy.visible)
 for k in baseline.far_batches:
  var a:MultiMesh=baseline.far_batches[k];var b:MultiMesh=lazy.far_batches[k]
  assert(a.instance_count==b.instance_count and b.visible_instance_count==0 and mesh_equal(a.mesh,b.mesh),"exact original source frame "+k)
 for k in baseline.near_scene_cache:assert(baseline.near_scene_cache[k]==lazy.near_scene_cache[k])
 # Rendering fixture only; never touches canonical RuntimeS7 state.
 var cow:Dictionary={}
 for a in lazy.agents:
  if a.id=="cow-001":cow=a;break
 assert(not cow.is_empty())
 lazy.focus=Vector3(cow.position.x,0.,cow.position.y);lazy.visible=true;lazy.active=true;lazy.update_visuals(true)
 assert(lazy.visual_nodes.has(cow.id))
 var source:Node3D=lazy.visual_nodes[cow.id].node;var inspect=source.find_children("*","AnimalA21Inspect",true,false)
 assert(inspect.size()==1 and inspect[0].identity==cow.id and inspect[0].find_children("*","PhysicsBody3D",true,false).size()>0)
 lazy.active=false;lazy.process_mode=Node.PROCESS_MODE_INHERIT
 var body:=inspect[0].find_children("*","PhysicsBody3D",true,false)[0] as PhysicsBody3D
 var shape:=body.find_children("*","CollisionShape3D",true,false)[0] as CollisionShape3D
 for i in range(3):await get_tree().physics_frame
 var query:=PhysicsRayQueryParameters3D.create(shape.global_position+Vector3.UP*2.,shape.global_position-Vector3.UP*.2,1)
 var hit:=get_world_3d().direct_space_state.intersect_ray(query);assert(hit.get("collider")==body and body.collision_layer==1)
 cam.position=source.global_position+Vector3(2.7,1.75,3.8);cam.look_at(source.global_position+Vector3.UP*.7);layer.hide()
 await RenderingServer.frame_post_draw
 var folder:=ProjectSettings.globalize_path("res://../qa/quality/M6/livestock-stream-a111");DirAccess.make_dir_recursive_absolute(folder)
 assert(get_viewport().get_texture().get_image().save_png(folder.path_join("component-actual-cow.png"))==OK)
 print("A111_LIVESTOCK_VISUAL_COMPONENT_PASS ",JSON.stringify({"actual_native":true,"production_arrival":false,"eager_build_ms":eager_ms,"lazy":lazy.stream_metrics(),"exact_pose_meshes":48,"same_near_resources":12,"source_cow_identity":cow.id,"source_inspector":true,"actual_collision_ray":true,"progress":progress_rows}))
 get_tree().quit()

