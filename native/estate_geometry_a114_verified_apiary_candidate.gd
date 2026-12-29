extends "res://estate_geometry_a111_greenhouse_proxy_skip_candidate.gd"
## A113 resource geometry retained exactly. Validate actual inherited baseline
## mesh identities and exact 18 authored source roots before replacing visual-only.
const VerifiedApiary114=preload("res://farm_apiary_a114_world_batch.gd")
var apiary114:VerifiedApiary114
var apiary_proof114:Dictionary={}
func build_trees()->void:
 var first:int=get_child_count()
 super.build_trees()
 if DisplayServer.get_name()=="headless":
  apiary_proof114={"applied":false,"headless_visual_skip":true,"actual_source_replaced":0}
  return
 var original:Array=plan.points
 var hives:Array=[]
 for p in original:
  if p.category=="lebah":hives.append(p)
 var old:Array[MeshInstance3D]=[]
 if hives.size()!=18 or original.size()!=171:
  apiary_proof114={"applied":false,"reason":"source count changed","actual_source_replaced":0};return
 for p in hives:
  var expected:=v(float(p.x),float(p.y),.99)
  var found:Array[MeshInstance3D]=[]
  for i in range(first,get_child_count()):
   var n:=get_child(i)
   if not n is MeshInstance3D:continue
   var mesh_node:=n as MeshInstance3D
   var b:=mesh_node.mesh as BoxMesh
   if b==null or b.size.distance_to(Vector3(.8,.48,.6))>.00001:continue
   if mesh_node.position.distance_to(expected)>.00001:continue
   var m:=mesh_node.material_override as StandardMaterial3D
   if m==null or m.albedo_color!=Color("#b68e54"):continue
   found.append(mesh_node)
  if found.size()!=1 or found[0] in old:
   apiary_proof114={"applied":false,"reason":"old exact hive visual selection changed","actual_source_replaced":0};return
  old.append(found[0])
 apiary114=VerifiedApiary114.new();apiary114.name="VerifiedA114EmptyApiary";apiary114.hide();add_child(apiary114)
 apiary114.build(hives)
 var valid:bool=apiary114.placements.size()==18 and apiary114.batches.size()==2 and apiary114.mesh_budget.size()==2 and apiary114.get_child_count()==20
 if valid:
  valid=apiary114.mesh_budget.get("Apis cerana",{}).get("triangles_exact",-1)==6144 and apiary114.mesh_budget.get("Kelulut Heterotrigona itama",{}).get("triangles_exact",-1)==6024 and apiary114.mesh_budget.get("Apis cerana",{}).get("batched_surfaces",-1)==10 and apiary114.mesh_budget.get("Kelulut Heterotrigona itama",{}).get("batched_surfaces",-1)==12
 var coords:Array=[];var gids:Array=[]
 if valid:
  for i in range(18):
   var p:Dictionary=hives[i];var mark:=apiary114.get_child(i) as Node3D
   var expect:=v(float(p.x),float(p.y),.04)
   if mark==null or mark.position.distance_to(expect)>.00001:valid=false;break
   coords.append({"species":p.species,"x":p.x,"z":p.y,"actual_world":str(mark.position),"rotation":mark.rotation.y});gids.append(old[i].get_instance_id())
 if not valid:
  apiary114.hide();apiary114.queue_free();apiary114=null
  apiary_proof114={"applied":false,"reason":"batch or position source parity failed","actual_source_replaced":0};return
 # Commit visual replacement only after all source-specific checks.
 # Remove legacy visual boxes before later static batching, leaving no duplicate.
 for n in old:n.hide();n.queue_free()
 apiary114.show()
 apiary_proof114={"applied":true,"actual_source_replaced":old.size(),"exact_native_roots":coords,"old_source_ids":gids,"source_plan_total":original.size(),"other_source_points":153,"batch":apiary114.mesh_budget,"live_bees":false,"stock_added":false}
 print("A114_VERIFIED_APIARY_READY ",JSON.stringify(apiary_proof114))
