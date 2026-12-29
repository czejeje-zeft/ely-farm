extends RefCounted
## Source-derived candidate registry. Exact original plan/crop source only.
const CROPS_SHA="829f37c442d66de2b8ccee8af3864e4597e920141636f81b194b5d21bdf889a8"
const PLAN_SHA="e5947d4948a4ebfdcd5f22c506683b715099b477a232e482429d4661f4733f7a"
const PLOT="rice-a115-50-53"
const AREA=24.0
const FIELD_ZONE="field-rice-a115-50-53-straw"
const TANK_ZONE="combine-a115-rice-grain-tank"
const FIELD=Rect2(47.,51.,6.,4.)
const HEADLAND=Rect2(43.,35.,12.,28.)
const START=Vector3(-150.,.05,-84.)
static func audited(geometry:Node3D)->Dictionary:
 if not is_instance_valid(geometry) or FileAccess.get_sha256("res://assets/generated/world/crop-sites.json")!=CROPS_SHA or FileAccess.get_sha256("res://assets/generated/world-plan.json")!=PLAN_SHA:return {"ok":false,"reason":"source layout hash mismatch"}
 var sites:Array=geometry.get("crop_sites")
 if sites.size()!=14805:return {"ok":false,"reason":"source count mismatch"}
 var reserved:Array=[];var rice:Array=[];var seen:Dictionary={}
 for p in sites:
  var pos:=Vector2(float(p[0]),float(p[1]))
  if not HEADLAND.has_point(pos):continue
  if str(p[2])!="feedcrop":return {"ok":false,"reason":"non-feedcrop inside reserved strip"}
  var grid:=Vector2i(roundi(pos.x/2.),roundi(pos.y/2.))
  if seen.has(grid):return {"ok":false,"reason":"duplicate source grid"}
  seen[grid]=true;reserved.append(p.duplicate(true))
  if FIELD.has_point(pos):rice.append(p.duplicate(true))
 if reserved.size()!=84 or rice.size()!=6:return {"ok":false,"reason":"exact 84/6 source site gate"}
 for gz in range(18,32):
  for gx in range(22,28):
   if not seen.has(Vector2i(gx,gz)):return {"ok":false,"reason":"missing canonical point"}
 # Source row spacing gives design rectangle, not surveyed land or mature crop.
 var polygon:=PackedVector2Array([Vector2(-153.,-74.),Vector2(-147.,-74.),Vector2(-147.,-70.),Vector2(-153.,-70.)])
 var tiles:Array=[]
 for i in range(40):
  var z:float=-74.+i*.1
  tiles.append(PackedVector2Array([Vector2(-153.,z),Vector2(-147.,z),Vector2(-147.,z+.1),Vector2(-153.,z+.1)]))
 return {"ok":true,"source_sha":CROPS_SHA,"plan_sha":PLAN_SHA,"plot_id":PLOT,"area_m2":AREA,"polygon":polygon,"tiles":tiles,"reserved_sites":reserved,"rice_sites":rice,"fallow_sites":78,"start":START,"field_only":true}
