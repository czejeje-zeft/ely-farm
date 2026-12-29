extends Node3D
class_name RiceFieldBindingS12
## Staged exact world source geometry. A100 removes its actual maize row first;
## this binding conserves both selections and all outside crop source ordinals.
const Own=preload("res://crop_row_ownership_s9.gd")
const Edge=preload("res://crop_edge_placement_s10.gd")
const Combine=preload("res://combine_field_candidate_r3.gd")
const RiceSource=preload("res://combine_a115_plot_registry.gd")
const Visual=preload("res://rice_source_visual_s11.gd")
const HEAD=Rect2(-157.,-90.,12.,28.)
const RICE=Rect2(-153.,-74.,6.,4.)
const START=Vector3(-150.,.05,-84.)
const END_Z=-67.62
const SOURCE_ROOT="res://assets/generated/crop-a44-native/"
const MACHINE_PATH="res://assets/machinery/combine-harvester-lod0.glb"
var source:Dictionary={}
var own:Own
var combine:Combine
var rice_visual:Visual
var bounds_cache:Dictionary={}
var edge_nodes:Dictionary={}
var edge_receipts:Array=[]
var selected_group_meta:Dictionary={}
var receipt:Dictionary={}
var field:CropFieldA47
var original_rows:Array=[]
var original_spatial:Dictionary={}
var grounded_floor:StaticBody3D
var grounded_sweep:Rect2
# Exact A125 hydro terrain rectangle [3,397]×[3,120], base -.22, height .26.
# No arbitrary nearest surface, collider disabling or relaxed penetration checks.
const FLOOR_CENTER=Vector3(0.,-.09,-63.5)
const FLOOR_SIZE=Vector3(394.,.26,117.)
func exact_floor(geometry:Node3D)->StaticBody3D:
 var found:Array[StaticBody3D]=[]
 for b in geometry.get_children():
  if b is not StaticBody3D or b.collision_layer!=1:continue
  for c in b.get_children():
   if c is not CollisionShape3D or c.disabled or c.shape is not BoxShape3D:continue
   if c.global_position.distance_to(FLOOR_CENTER)<.00001 and c.global_basis.is_equal_approx(Basis.IDENTITY) and c.shape.size.distance_to(FLOOR_SIZE)<.00001:found.append(b)
 return found[0] if found.size()==1 else null
func collision_detail(c:KinematicCollision3D)->Dictionary:
 if c.get_collision_count()==0:return {}
 var obj:Variant=c.get_collider(0)
 return {"collider":str(obj.get_path()) if obj is Node else str(obj),"normal":str(c.get_normal(0)),"depth_m":c.get_depth(),"travel":str(c.get_travel())}
func reject(reason:String)->Dictionary:
 if is_instance_valid(field):
  field.rows=original_rows;field.spatial=original_spatial
  if field.rendered:field.refresh()
 for n in get_children():n.free()
 edge_nodes={};receipt={};source={};grounded_floor=null
 return {"ok":false,"reason":reason}
func rect_distance(a:Rect2,b:Rect2)->float:
 var dx:float=maxf(0.,maxf(a.position.x-b.end.x,b.position.x-a.end.x))
 var dz:float=maxf(0.,maxf(a.position.y-b.end.y,b.position.y-a.end.y))
 return Vector2(dx,dz).length()
func original_bounds(kind:String)->AABB:
 if bounds_cache.has(kind):return bounds_cache[kind]
 var pack=load(SOURCE_ROOT+kind+"-lod0.glb") as PackedScene
 if pack==null:return AABB()
 var n:=pack.instantiate() as Node3D;add_child(n)
 var a:=Edge.mesh_bounds(n,n);n.free();bounds_cache[kind]=AABB(Vector3(-a.size.x*.5,0.,-a.size.z*.5),a.size);return bounds_cache[kind]
func group_bounds(row:Dictionary)->AABB:
 var t:=Transform3D(Basis(Vector3.UP,float(row.yaw)).scaled_local(row.scale),row.point)
 return t*original_bounds(row.model)
func area_rect(a:AABB)->Rect2:return Edge.planar(a)
func place_edge(own:Own,id:int,kind:String,part:int,forbidden:Rect2)->Node3D:
 var p:Array=own.sites[id]
 var anchor:=Vector3(p[0]-200.,.05,p[1]-125.)
 var best:Node3D
 var best_gap:float=-1.
 for yaw in [0.,PI*.5,PI,PI*1.5]:
  var n:Node3D=Edge.make_maize(self,kind,part,anchor,yaw)
  if n==null:continue
  var a:=Edge.mesh_bounds(n);var r:=area_rect(a)
  var gap:=rect_distance(r,forbidden)
  if not r.intersects(forbidden) and gap>best_gap:
   if is_instance_valid(best):best.free()
   best=n;best_gap=gap
  else:n.free()
 if is_instance_valid(best):
  edge_receipts.append({"source_ordinal":id,"source_anchor":[anchor.x,anchor.y,anchor.z],"source_model":kind,"plant_cluster":part,"yaw":best.rotation.y,"clearance_m":best_gap,"triangles":Edge.mesh_tris(best)})
 return best
func obstacle_for(a:AABB,parent:Node3D)->void:
 var body:=StaticBody3D.new();parent.add_child(body);body.global_position=a.get_center();body.collision_layer=1
 var cs:=CollisionShape3D.new();body.add_child(cs);var box:=BoxShape3D.new();box.size=a.size;cs.shape=box
func install(geometry:Node3D,source_field:CropFieldA47,maize_cell:CropCellRegistryPlayableS8,require_grounded_floor:bool=false)->Dictionary:
 if not receipt.is_empty() or not is_instance_valid(geometry) or not is_instance_valid(source_field) or not is_instance_valid(maize_cell) or not maize_cell.binding_ok:return {"ok":false,"reason":"actual canonical maize source required"}
 field=source_field;original_rows=field.rows.duplicate();original_spatial=field.spatial.duplicate(true)
 if require_grounded_floor:
  grounded_floor=exact_floor(geometry)
  if not is_instance_valid(grounded_floor):return reject("exact hydro field floor not unique")
 source=RiceSource.audited(geometry)
 if not source.get("ok",false):return reject("exact source design rejected")
 own=Own.new()
 if not own.build(field,maize_cell.exact_row):return reject("source ownership / prior maize row mismatch")
 for id in own.by_id:
  var g:Dictionary=own.by_id[id];selected_group_meta[id]={"count":g.ids.size(),"part":g.ids.find(id),"model":g.row.model}
 var head_ids:=own.ids_in(Rect2(43,35,12,28),"feedcrop")
 var review:=own.reserve("approved-headland-source",head_ids,true)
 if not review.get("ok",false) or review.selected_count!=84 or review.outside_split_rows.size()!=9:return reject("exact headland reservation mismatch")
 var sweep:=Rect2(START.x+Combine.HEADER_MIN.x,START.z+Combine.CAB_MIN.z,Combine.HEADER_MAX.x-Combine.HEADER_MIN.x,END_Z+Combine.HEADER_MAX.z-(START.z+Combine.CAB_MIN.z))
 if not HEAD.encloses(sweep):return reject("source swept bounds")
 grounded_sweep=sweep
 var affected:Array=[]
 for group in own.groups:
  var row:Dictionary=group.row
  if not Rect2(-165.,-98.,28.,45.).has_point(Vector2(row.point.x,row.point.z)):continue
  var bounds:=group_bounds(row)
  if not bounds.has_volume():return reject("actual source asset bounds unavailable")
  if area_rect(bounds).intersects(HEAD):
   if row.model not in Edge.PHASE_PATHS:return reject("non-maize headland boundary blocker")
   affected.append(group.ids.duplicate())
 for ids in affected:
  var tmp:Dictionary={}
  for id in ids:
   var meta:Dictionary=selected_group_meta[id]
   if int(meta.count)!=2:return reject("source singleton cannot be silently clipped")
   var n:=place_edge(own,id,meta.model,int(meta.part),HEAD)
   if not is_instance_valid(n):return reject("whole rooted source edge geometry blocked")
   tmp[id]=n
  if not own.reserve("edge-visual-only",ids).get("ok",false):return reject("edge ownership conservation failed")
  for id in tmp:edge_nodes[id]=tmp[id]
 if edge_nodes.size()!=31 or own.by_id.size()+84+2+edge_nodes.size()!=9374 or own.reserved.size()!=84+2+edge_nodes.size():return reject("source count conservation")
 var obstacle_root:=Node3D.new();obstacle_root.name="ExactSourceCropClearanceColliders";add_child(obstacle_root)
 var min_gap:float=1000.;var obstacle_count:int=0
 for g in own.groups:
  var row:Dictionary=g.row
  if not Rect2(-165.,-98.,28.,45.).has_point(Vector2(row.point.x,row.point.z)):continue
  var bounds:=group_bounds(row);var r:=area_rect(bounds)
  if r.intersects(sweep):return reject("source crop swept collision")
  min_gap=minf(min_gap,rect_distance(r,sweep));obstacle_for(bounds,obstacle_root);obstacle_count+=1
 for id in edge_nodes:
  var bounds:=Edge.mesh_bounds(edge_nodes[id]);var r:=area_rect(bounds)
  if r.intersects(sweep):return reject("source edge swept collision")
  min_gap=minf(min_gap,rect_distance(r,sweep));obstacle_for(bounds,obstacle_root);obstacle_count+=1
 if obstacle_count!=96 or min_gap<.1:return reject("actual conservative source envelope clearance")
 combine=Combine.new();combine.name="ActualFieldOnlySourceCombine";add_child(combine);combine.global_position=START
 if not combine.configure(MACHINE_PATH):return reject("exact combine source unavailable")
 if require_grounded_floor:
  # Read exact verified source box top, not a guessed visual height.
  var floor_shape:=grounded_floor.get_child(0) as CollisionShape3D
  var top:float=floor_shape.global_position.y+(floor_shape.shape as BoxShape3D).size.y*.5
  if absf(top-.04)>.00001 or not combine.set_grounded_start(top):return reject("exact source floor datum rejected")
 rice_visual=Visual.new();add_child(rice_visual)
 if not rice_visual.setup(source):return reject("rice source phase assets rejected")
 receipt={"ok":true,"plot_id":source.plot_id,"source_sha":source.source_sha,"native_verified":false,"maize_source_sites":2,"rice_source_sites":6,"reserved_headland_sites":84,"outside_edge_sites":edge_nodes.size(),"remaining_original_sites":own.by_id.size(),"actual_swept_crop_obstacles":obstacle_count,"min_clearance_m":min_gap,"field_only":true}
 return receipt.duplicate(true)
func validate_physical_start()->bool:
 if not receipt.get("ok",false) or not is_instance_valid(combine):return false
 combine.force_update_transform()
 var hit:=KinematicCollision3D.new()
 if combine.test_move(combine.global_transform,Vector3.ZERO,hit,.001,true):
  print("S12_MACHINE_START_COLLISION ",JSON.stringify(collision_detail(hit)));return false
 if combine.field_grounded:
  if not is_instance_valid(grounded_floor):return false
  var space:=get_world_3d().direct_space_state
  var ray_count:int=0
  # Actual physical floor identity throughout the full swept envelope.
  for x in [grounded_sweep.position.x,grounded_sweep.get_center().x,grounded_sweep.end.x]:
   for z in [grounded_sweep.position.y,grounded_sweep.get_center().y,grounded_sweep.end.y]:
    var q:=PhysicsRayQueryParameters3D.create(Vector3(x,6.,z),Vector3(x,-1.,z),1,[combine.get_rid()])
    var reply:=space.intersect_ray(q)
    if reply.is_empty() or reply.collider!=grounded_floor or absf(reply.position.y-combine.field_ground_y)>.00001 or reply.normal.dot(Vector3.UP)<.9999:
     print("S12_FIELD_FLOOR_RAY_REJECTED ",x," ",z," ",reply);return false
    ray_count+=1
  var swept:=KinematicCollision3D.new()
  if combine.test_move(combine.global_transform,Vector3(0.,0.,END_Z-START.z),swept,.001,true):
   print("S12_MACHINE_SWEEP_COLLISION ",JSON.stringify(collision_detail(swept)));return false
  receipt["grounded_floor_verified"]=true
  receipt["grounded_floor_path"]=str(grounded_floor.get_path())
  receipt["field_ground_y"]=combine.field_ground_y
  receipt["parked_world_y"]=combine.parked_world_position.y
  receipt["hull_bottom_clearance_m"]=combine.parked_world_position.y+Combine.CAB_MIN.y-combine.field_ground_y
  receipt["actual_floor_rays"]=ray_count
  receipt["actual_whole_sweep_clear"]=true
 return true
