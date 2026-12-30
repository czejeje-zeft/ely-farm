extends RefCounted
## Diagnostic-only source owner inventory; never mutates source.
static func snapshot(world:Node,binder:Node)->Dictionary:
 var geometry:Dictionary=binder.geometry_receipt()
 geometry["tile_node_id"]=binder.tile.get_instance_id()
 geometry["a57_node_id"]=binder.a57.get_instance_id()
 geometry["tile_visible"]=binder.tile.is_visible_in_tree()
 geometry["tile_local_visible"]=binder.tile.visible
 geometry["a57_local_visible"]=binder.a57.visible
 var collars:Dictionary={}
 var ordered:Array=binder.static_collision_receipt(world)
 for n in world.geometry.find_children("*","CollisionShape3D",true,false):
  var c:=n as CollisionShape3D
  var body:=c.get_parent() as StaticBody3D
  if not body:continue
  var ancestors:Array=[]
  var p:Node=body
  while p and p!=world.geometry:
   var script:Script=p.get_script()
   ancestors.append({"name":str(p.name),"id":p.get_instance_id(),"class":p.get_class(),"script":script.resource_path if script else ""})
   p=p.get_parent()
  collars[str(c.get_path())]={"collider_id":c.get_instance_id(),"body_id":body.get_instance_id(),"body_path":str(body.get_path()),"global_transform":str(c.global_transform),"body_transform":str(body.global_transform),"local_transform":str(c.transform),"disabled":c.disabled,"shape_id":c.shape.get_instance_id() if c.shape else 0,"shape_class":c.shape.get_class() if c.shape else "", "collision_layer":body.collision_layer,"collision_mask":body.collision_mask,"ancestors":ancestors}
 var immutable:Dictionary={"geometry":geometry,"collision_ordered":ordered,"collision_detail":collars}
 return {"state":immutable,"sha256":JSON.stringify(immutable).sha256_text(),"collision_count":ordered.size(),"clock":world.simulation_climate.clock.state(),"process_frame":Engine.get_process_frames(),"physics_frame":Engine.get_physics_frames(),"wallclock_ms":Time.get_ticks_msec(),"tree_paused":world.get_tree().paused,"actor_control":world.player.control_enabled,"actor_transform":str(world.player.global_transform)}
static func changed_fields(a:Dictionary,b:Dictionary)->Dictionary:
 var out:Dictionary={}
 for key in a:
  if not b.has(key) or a[key]!=b[key]:out[str(key)]={"before":a[key],"after":b.get(key,null)}
 for key in b:
  if not a.has(key):out[str(key)]={"before":null,"after":b[key]}
 return out
static func diff(a:Dictionary,b:Dictionary)->Dictionary:
 var x:Dictionary=a.state.collision_detail
 var y:Dictionary=b.state.collision_detail
 var added:Dictionary={}
 var removed:Dictionary={}
 var changed:Dictionary={}
 for path in x:
  if not y.has(path):removed[path]=x[path]
  elif x[path]!=y[path]:changed[path]=changed_fields(x[path],y[path])
 for path in y:
  if not x.has(path):added[path]=y[path]
 var geom:=changed_fields(a.state.geometry,b.state.geometry)
 var same_order:bool=a.state.collision_ordered==b.state.collision_ordered
 var first_added:Array=added.keys().slice(0,8)
 var first_removed:Array=removed.keys().slice(0,8)
 var first_changed:Array=changed.keys().slice(0,8)
 return {"same":a.state==b.state,"geometry_changes":geom,"added":added,"removed":removed,"changed":changed,"added_count":added.size(),"removed_count":removed.size(),"changed_count":changed.size(),"ordered_canonical_collision_equal":same_order,"first_added":first_added,"first_removed":first_removed,"first_changed":first_changed}
static func concise(d:Dictionary)->Dictionary:
 return {"same":d.same,"geometry_changes":d.geometry_changes,"ordered_canonical_collision_equal":d.ordered_canonical_collision_equal,"added_count":d.added_count,"removed_count":d.removed_count,"changed_count":d.changed_count,"first_added":d.first_added,"first_removed":d.first_removed,"first_changed_fields":{str(d.first_changed[0]):d.changed[d.first_changed[0]]} if not d.first_changed.is_empty() else {}}
static func settle(world:Node,binder:Node,previous:Dictionary)->Dictionary:
 var consecutive:int=1
 var rows:Array=[]
 var prior:Dictionary=previous
 var monotonic:bool=true
 for i in range(12):
  await world.get_tree().process_frame
  var snap:=snapshot(world,binder)
  var delta:=diff(prior,snap)
  monotonic=monotonic and float(snap.clock.elapsed_game_ms)>=float(prior.clock.elapsed_game_ms)
  consecutive=consecutive+1 if delta.same else 1
  rows.append({"snapshot":snap,"delta_from_previous":delta,"consecutive_exact_states":consecutive})
  print("A151_OWNER_SETTLE_FRAME ",i," ",JSON.stringify(concise(delta))," identical=",consecutive)
  prior=snap
  if consecutive>=3:break
 return {"rows":rows,"three_exact_consecutive_snapshots":consecutive>=3,"clock_monotonic":monotonic,"last_sha256":prior.sha256}
static func save(path:String,data:Dictionary)->bool:
 var file:=FileAccess.open(path,FileAccess.WRITE)
 if not file:return false
 file.store_string(JSON.stringify(data))
 file.close()
 return true
