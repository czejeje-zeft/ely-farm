extends "res://needs_stations_s5.gd"
# Isolated R2 house adapter only. Same verified canonical Bridge/needs
# action lifecycle; consume the actual installed source-geometry anchor
# provider instead of hardcoded old floorplan coordinates.
const SourceAnchors=preload("res://house_station_anchors_a100.gd")
func install(h:HouseA15Builder,p:EstatePlayer,b:RefCounted)->Dictionary:
 house=h;actor=p;bridge=b;assert(get_parent()==house and bridge.goods and bridge.clock and bridge.needs)
 initial_collision=physical_collision()
 var anchors:Dictionary=SourceAnchors.new().build(house);assert(anchors.size()==14)
 var names:Dictionary={"main_table":{"kind":"table","title":"Dining table"},"main_bed":{"kind":"bed","title":"Master bed"},"house_shower":{"kind":"shower","title":"Shared bathroom shower"}}
 for id in names:
  assert(anchors.has(id),"actual validated new source anchor missing")
  var r:Dictionary=anchors[id].duplicate(true);r.merge(names[id],true)
  assert(r.point is Vector3 and r.size is Vector3 and r.approach_plan is Vector2 and r.actual_source_bounds is AABB and r.actual_source_transform is Transform3D and r.room_rects is Array)
  var n:=Target.new();n.name=id;add_child(n);n.position=r.point;n.setup(id,r.title,r.size,Callable(self,"offer_station"));targets[id]=n;definitions[id]=r
 var after:=physical_collision()
 for id in initial_collision:assert(after.get(id)==initial_collision[id],"original R2 collision altered")
 assert(after.size()==initial_collision.size()+targets.size())
 build_panel();return {"source_layout":definitions.duplicate(true),"original_collision_count":initial_collision.size(),"added_thin_ray_targets":targets.size(),"original_collision_unchanged":true,"actual_r2_source_anchor_provider":true,"same_needs_bridge":true}
func room_contains(id:String)->bool:
 var local:Vector3=house.to_local(actor.global_position);var pos:=Vector2(local.x+7.5,local.z+9.)
 if absf(local.y-house.floor_y)>.65:return false
 for station in definitions.values():
  if station.room!=id:continue
  for r in station.room_rects:
   if Rect2(float(r[0]),float(r[1]),float(r[2]),float(r[3])).has_point(pos):return true
 return false
func offer_station(id:String)->bool:
 # A new action must begin physically grounded on the installed room floor.
 # Existing active action reach continues to use parent distance/raycast.
 if not actor.is_on_floor():return false
 return super.offer_station(id)
