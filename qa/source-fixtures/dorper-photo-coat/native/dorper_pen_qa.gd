extends "res://estate_integrated_a124_farm_life_review.gd"
## QA-only actual Year1 pen visual preview. Never approve arrival or write any save.
const ROOT_PATH="res://assets/generated/animals-a21/"
const ALT_PATH=ROOT_PATH+"dorper-coat-qa/"
const PREFIX="rigged-dorper-sheep-lod"
var out:String
var measurements:Array=[]
var texture_rows:Array=[]
var source_mats:Array[StandardMaterial3D]=[]
var alternative_mats:Array[StandardMaterial3D]=[]
var m:AnimalA21Manager
var qa_cam:Camera3D
var baseline_agents:Array
var baseline_ledger:Dictionary
var baseline_herd:Dictionary
var baseline_ids:Array
var pen_center:Vector3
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
func clip_proof(n:Node)->Dictionary:
 var ap:AnimationPlayer=n.find_children("*","AnimationPlayer",true,false)[0]
 var sk:Skeleton3D=n.find_children("*","Skeleton3D",true,false)[0]
 assert(sk.get_bone_count()==18)
 var bones:Array=[]
 for i in range(sk.get_bone_count()):bones.append([sk.get_bone_name(i),sk.get_bone_parent(i),sk.get_bone_rest(i)])
 var clips:Dictionary={}
 for name in ["idle","walk","graze"]:
  assert(ap.has_animation(name));var a:=ap.get_animation(name);var tracks:Array=[]
  for i in range(a.get_track_count()):
   var keys:Array=[]
   for j in range(a.track_get_key_count(i)):keys.append([a.track_get_key_time(i,j),a.track_get_key_value(i,j),a.track_get_key_transition(i,j)])
   tracks.append([str(a.track_get_path(i)),a.track_get_type(i),a.track_get_interpolation_type(i),keys])
  clips[name]=[a.length,a.loop_mode,tracks]
 var skin:=mesh_node(n).skin;assert(skin)
 var binds:Array=[]
 for j in range(skin.get_bind_count()):binds.append([skin.get_bind_bone(j),skin.get_bind_name(j),skin.get_bind_pose(j)])
 return {"bones":hash_variant(bones),"clips":hash_variant(clips),"skin":hash_variant(binds)}
func compare_imports()->void:
 for lod in range(3):
  var src:=load(ROOT_PATH+PREFIX+str(lod)+".glb") as PackedScene
  var dst:=load(ALT_PATH+PREFIX+str(lod)+".glb") as PackedScene
  assert(src and dst)
  var a:=src.instantiate();var b:=dst.instantiate()
  var am:=mesh_node(a);var bm:=mesh_node(b)
  assert(am.mesh.get_surface_count()==1 and bm.mesh.get_surface_count()==1)
  var aa:=am.mesh.surface_get_arrays(0);var ba:=bm.mesh.surface_get_arrays(0)
  assert(aa==ba,"native geometry changed LOD"+str(lod))
  var rig:=clip_proof(a);assert(clip_proof(b)==rig)
  var ma:=am.mesh.surface_get_material(0) as StandardMaterial3D
  var mb:=bm.mesh.surface_get_material(0) as StandardMaterial3D
  assert(ma and mb and ma.normal_enabled and mb.normal_enabled and ma.albedo_color==mb.albedo_color and ma.normal_scale==mb.normal_scale)
  var sa:=tex(ma.albedo_texture);var sb:=tex(mb.albedo_texture)
  var na:=tex(ma.normal_texture);var nb:=tex(mb.normal_texture)
  var oa:=tex(ma.roughness_texture);var ob:=tex(mb.roughness_texture)
  assert(same_layout(sa,sb) and same_layout(na,nb) and same_layout(oa,ob))
  assert(sa.decoded_sha256!=sb.decoded_sha256 and na.decoded_sha256!=nb.decoded_sha256)
  assert(oa.decoded_sha256==ob.decoded_sha256)
  var alt:=ma.duplicate() as StandardMaterial3D
  alt.albedo_texture=mb.albedo_texture;alt.normal_texture=mb.normal_texture
  assert(alt.roughness_texture==ma.roughness_texture and alt.metallic_texture==ma.metallic_texture)
  source_mats.append(ma);alternative_mats.append(alt)
  texture_rows.append({"lod":lod,"triangles":aa[Mesh.ARRAY_INDEX].size()/3,"geometry_sha256":hash_variant(aa),"rig":rig,"source":{"albedo":sa,"normal":na,"orm":oa},"candidate":{"albedo":sb,"normal":nb,"orm":ob}})
  a.free();b.free()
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
func swap_materials(enabled:bool)->int:
 var count:=0
 for id in m.visual_nodes:
  if not str(id).begins_with("dorper-"):continue
  var v:Dictionary=m.visual_nodes[id];var node:=mesh_node(v.node)
  assert(node.mesh.surface_get_material(0)==source_mats[v.lod] and node.material_override==null)
  node.set_surface_override_material(0,alternative_mats[v.lod] if enabled else null)
  assert(node.get_active_material(0)==(alternative_mats[v.lod] if enabled else source_mats[v.lod]))
  count+=1
 for k in m.far_batches:
  if not str(k).begins_with("dorper-"):continue
  var mm:MultiMesh=m.far_batches[k]
  assert(mm.mesh.surface_get_material(0)==(source_mats[2] if enabled else alternative_mats[2]))
  mm.mesh.surface_set_material(0,alternative_mats[2] if enabled else source_mats[2])
  assert(mm.mesh.surface_get_material(0)==(alternative_mats[2] if enabled else source_mats[2]))
 return count
func marker_target(enabled:bool,who:String)->void:
 var marker:=StandardMaterial3D.new();marker.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;marker.albedo_color=Color(1.,0.,1.)
 if m.visual_nodes.has(who):
  var v:Dictionary=m.visual_nodes[who];var node:=mesh_node(v.node)
  node.set_surface_override_material(0,marker if enabled else null)
 else:
  # All distant Dorper pose meshes share a source material; marker reveals actual far raster ownership.
  for k in m.far_batches:
   if str(k).begins_with("dorper-"):
    var mm:MultiMesh=m.far_batches[k];mm.mesh.surface_set_material(0,marker if enabled else source_mats[2])
func capture(tag:String)->void:
 for i in range(4):await RenderingServer.frame_post_draw
 var img:=get_viewport().get_texture().get_image();assert(img.save_png(out.path_join(tag+".png"))==OK)
 print("DORPER_ACTUAL_CAPTURE ",tag)
func stage_pose()->void:
 m.focus_override=false;m.update_visuals(true)
 for i in range(3):await get_tree().physics_frame
 for v in m.visual_nodes.values():
  var ap:AnimationPlayer=v.animation;ap.speed_scale=0.;ap.advance(0.)
  var sk:Skeleton3D=v.node.find_children("*","Skeleton3D",true,false)[0];sk.force_update_all_bone_transforms()
func clear_ray(eye:Vector3,target:Vector3,who:String)->bool:
 var ray:=PhysicsRayQueryParameters3D.create(eye,target,1,[player.get_rid()])
 var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
 if hit.is_empty():return true
 if m.visual_nodes.has(who):
  var animal:Node3D=m.visual_nodes[who].node
  return animal.is_ancestor_of(hit.collider)
 return false
func review()->void:
 out=OS.get_environment("ELY_DORPER_OUT");assert(not out.is_empty() and DisplayServer.get_name()!="headless")
 DirAccess.make_dir_recursive_absolute(out)
 assert(simulation_fault.is_empty() and source_ready8 and source_ready12 and not shared_runtime.livestock_arrived)
 assert(home.house.facade_a55_proof().all_wall_surfaces_exact_material and lights_a55.fixture_count==45)
 m=geometry.animals;assert(m==living and m.agents.size()==206 and not m.active and not m.visible)
 baseline_agents=m.agents.duplicate(true);baseline_herd=m.herd.animals.duplicate(true)
 for a in m.agents:baseline_ids.append(a.id)
 lookdev_mode=true;simulation_climate.running=false;set_process(false);set_physics_process(false)
 climate_director.process_mode=Node.PROCESS_MODE_DISABLED;lights_a55.process_mode=Node.PROCESS_MODE_DISABLED
 player.set_pov(false);player.set_control(false)
 var st:Dictionary=simulation_climate.clock.state();st.elapsed_game_ms=12483000000;st.fractional_game_ms=0.;st.paused=true
 assert(simulation_climate.clock.restore(st));simulation_climate._sync();climate_director.apply_sample();geometry.update_weather_appearance(simulation_climate.sample());apply_a55_sample(simulation_climate.sample())
 baseline_ledger=shared_runtime.state().duplicate(true)
 m.set_process(false);m.set_physics_process(false)
 assert(m.has_method("ensure_original_visuals"))
 m.call("ensure_original_visuals");assert(m.far_batches.size()==48 and m.near_scene_cache.size()==12)
 compare_imports()
 var f:=FileAccess.open(out.path_join("native-import-proof.json"),FileAccess.WRITE);f.store_string(JSON.stringify(texture_rows,"  "));f.close()
 m.visible=true;m.active=true
 qa_cam=Camera3D.new();qa_cam.fov=60.;add_child(qa_cam);qa_cam.current=true
 get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_DISABLED
 get_tree().paused=true
 var sheep:Dictionary={}
 for a in m.agents:
  if a.id=="dorper-001":sheep=a;break
 assert(not sheep.is_empty())
 var target:=m.to_global(Vector3(sheep.position.x,.51,sheep.position.y))
 pen_center=target
 var heading:=float(sheep.heading)
 # At each distance pick a physically clear ray into the actual unchanged pen.
 for distance in [2.4,7.5,15.0]:
  var chosen:=false
  var expected_lod:=0 if distance<6. else 1 if distance<10. else 2
  for angle in [1.2,-1.2,1.65,-1.65,.7,-.7,2.2,-2.2]:
   var y:float=1.05 if distance<10. else 3.0
   var rad:=sqrt(distance*distance-(y-.51)*(y-.51))
   var at:=target+Vector3(sin(heading+float(angle))*rad,y-.51,cos(heading+float(angle))*rad)
   qa_cam.global_position=at;qa_cam.look_at(target,Vector3.UP)
   await stage_pose()
   var target_lod_ok:bool=(m.visual_nodes.has(sheep.id) and m.visual_nodes[sheep.id].lod==expected_lod) if expected_lod<2 else not m.visual_nodes.has(sheep.id)
   if target_lod_ok and clear_ray(at,target,sheep.id):
    chosen=true;break
  assert(chosen,"no real clear pen view at "+str(distance))
  if expected_lod<2:assert(m.visual_nodes.has(sheep.id) and m.visual_nodes[sheep.id].lod==expected_lod)
  else:
   assert(not m.visual_nodes.has(sheep.id))
   var found_far:=0
   for k in m.far_batches:
    if str(k).begins_with("dorper-"):
     var mm:MultiMesh=m.far_batches[k]
     for i in range(mm.visible_instance_count):
      if (mm.get_instance_transform(i).origin-Vector3(sheep.position.x,0.,sheep.position.y)).length()<.0001:found_far+=1
   assert(found_far==1,"target exact far pose not drawn")
  var before:=stable_state();var tag:="lod"+str(expected_lod)
  marker_target(true,sheep.id);await capture(tag+"-owner-marker");marker_target(false,sheep.id)
  assert(stable_state()==before)
  await capture(tag+"-source")
  var n:=swap_materials(true)
  assert(stable_state()==before)
  await capture(tag+"-candidate")
  assert(stable_state()==before)
  swap_materials(false)
  await capture(tag+"-restored")
  assert(stable_state()==before)
  measurements.append({"lod":expected_lod,"distance":distance,"target_id":sheep.id,"native_near_swaps":n,"state":before,"source_ray_clear":true})
  var proof:=FileAccess.open(out.path_join("native-pen-proof.json"),FileAccess.WRITE);proof.store_string(JSON.stringify({"texture_receipts":texture_rows,"views":measurements,"source_arrival_still_false":not shared_runtime.livestock_arrived,"canonical_animals":baseline_ids.size(),"dorper_count":24},"  "));proof.close()
 m.active=false;m.visible=false
 assert(m.agents==baseline_agents and m.herd.animals==baseline_herd and shared_runtime.state()==baseline_ledger and not shared_runtime.livestock_arrived)
 print("DORPER_ACTUAL_PEN_NATIVE_AB_PASS 24/206 3LOD exact source ledger/geometry/rig/poses")
 get_tree().quit(0)
