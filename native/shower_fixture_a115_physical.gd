extends Node
## Real R61 shower tray support and wet-zone occupancy. Source glass, valve,
## head, walls and furnishings remain unchanged. Actual player stays clothed
## and grounded; this does not author a body-washing animation.
var actor:EstatePlayer
var shower:Node3D
var tray_mesh:MeshInstance3D
var nozzle_mesh:MeshInstance3D
var tray_box:AABB
var nozzle_point:Vector3
var tray_body:StaticBody3D
var tray_shape:CollisionShape3D
var source_glass:StaticBody3D
var glass_shape:CollisionShape3D
var glass_transform:Transform3D
var glass_id:int
var tray_mesh_transform:Transform3D
var nozzle_mesh_transform:Transform3D
var source_transform:Transform3D
var active:bool=false
var claims:int=0
var releases:int=0
var refusals:int=0
var entered_pose:Transform3D
var last_reason:String=""
func install(h:HouseA15Builder,p:EstatePlayer)->bool:
 actor=p;shower=h.interior.get_node_or_null("bath-shower") as Node3D
 if not is_instance_valid(shower):return false
 var r:Dictionary=h.call("source_row_a100","bath-shower");var w:float=r.w;var d:float=r.d
 for m in shower.get_children():
  if m is MeshInstance3D:
   var b:AABB=m.transform*m.get_aabb()
   if absf(m.position.y-.0275)<.001 and absf(b.size.x-w)<.004 and absf(b.size.y-.055)<.004 and absf(b.size.z-d)<.004:
    assert(tray_mesh==null);tray_mesh=m;tray_box=b
   if absf(m.position.y-2.056)<.001 and absf(b.size.x-.215)<.006 and absf(b.size.z-.213)<.006:
    assert(nozzle_mesh==null);nozzle_mesh=m;nozzle_point=Vector3(b.get_center().x,b.position.y,b.get_center().z)
  elif m is StaticBody3D:
   for c in m.get_children():
    if c is CollisionShape3D and c.shape is BoxShape3D and c.shape.size.distance_to(Vector3(w*.54,1.99,.018))<.004:
     assert(source_glass==null);source_glass=m;glass_shape=c
 if not is_instance_valid(tray_mesh) or not is_instance_valid(nozzle_mesh) or not is_instance_valid(source_glass):return false
 glass_id=glass_shape.shape.get_instance_id();glass_transform=glass_shape.global_transform;tray_mesh_transform=tray_mesh.global_transform;nozzle_mesh_transform=nozzle_mesh.global_transform;source_transform=shower.global_transform
 # The rendered 55mm tray was previously visual only. Give that exact source
 # mesh footprint a collider; no bounding box around the full shower.
 tray_body=StaticBody3D.new();tray_body.name="PhysicalSourceShowerTrayA115";tray_body.collision_layer=1;tray_body.collision_mask=2;shower.add_child(tray_body);tray_body.position=tray_box.get_center()
 tray_shape=CollisionShape3D.new();var b:=BoxShape3D.new();b.size=tray_box.size;tray_shape.shape=b;tray_body.add_child(tray_shape)
 return true
func exact_source()->bool:
 return is_instance_valid(tray_mesh) and is_instance_valid(nozzle_mesh) and is_instance_valid(glass_shape) and tray_mesh.global_transform.is_equal_approx(tray_mesh_transform) and nozzle_mesh.global_transform.is_equal_approx(nozzle_mesh_transform) and shower.global_transform.is_equal_approx(source_transform) and glass_shape.global_transform.is_equal_approx(glass_transform) and glass_shape.shape.get_instance_id()==glass_id
func actual_support()->Dictionary:
 if not exact_source() or not actor.is_on_floor():return {}
 var q:=PhysicsRayQueryParameters3D.create(actor.global_position+Vector3.UP*.06,actor.global_position-Vector3.UP*.12,1,[actor.get_rid()]);var hit:=actor.get_world_3d().direct_space_state.intersect_ray(q)
 if hit.is_empty() or hit.collider!=tray_body or hit.normal.y<.90:return {}
 var expected:float=shower.to_global(Vector3(0.,tray_box.end.y,0.)).y
 if absf(hit.position.y-expected)>.002 or absf(actor.global_position.y-expected)>.025:return {}
 return {"actual_source_tray_support":true,"contact_world":hit.position,"feet_to_tray_m":actor.global_position.y-expected,"surface_normal_y":hit.normal.y}
func inside()->bool:
 if not exact_source():last_reason="Actual source shower unavailable";return false
 var q:=shower.to_local(actor.global_position)
 var capsule:CollisionShape3D=null
 for c in actor.get_children():
  if c is CollisionShape3D and c.shape is CapsuleShape3D:capsule=c;break
 if capsule==null:last_reason="Player collision missing";return false
 var radius:float=capsule.shape.radius;var margin:float=radius+.008
 if q.x<tray_box.position.x+margin or q.x>tray_box.end.x-margin or q.z<tray_box.position.z+margin or q.z>tray_box.end.z-margin:
  last_reason="Step fully inside the shower tray";return false
 if Vector2(q.x-nozzle_point.x,q.z-nozzle_point.z).length()>.25:last_reason="Stand beneath the actual shower head";return false
 if actual_support().is_empty():last_reason="Stand grounded on the actual shower tray";return false
 # Existing capsule, body mask and static glass collision remain intact.
 return true
func claim()->bool:
 if active or not inside():refusals+=1;return false
 entered_pose=actor.global_transform;active=true;claims+=1;last_reason="";return true
func valid_active()->bool:
 return active and actor.global_transform.origin.distance_to(entered_pose.origin)<.015 and inside()
func release()->void:
 if active:active=false;releases+=1
func proof()->Dictionary:
 return {"actual_source_tray_bounds":str(tray_box),"actual_source_nozzle_local":str(nozzle_point),"actual_tray_top_world":shower.to_global(Vector3(0.,tray_box.end.y,0.)).y,"source_glass_unchanged":exact_source(),"tray_collider_source_bounds_exact":(tray_shape.shape as BoxShape3D).size.is_equal_approx(tray_box.size),"claims":claims,"releases":releases,"refusals":refusals,"active":active,"actual_support":actual_support(),"visible_washing_animation":false,"no_avatar_nudity":true}
