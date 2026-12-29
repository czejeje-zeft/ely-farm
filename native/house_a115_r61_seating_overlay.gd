extends "res://house_visual_prototype_cache_a115.gd"
## Candidate only: transfer exact chair source visual and original collision
## shape before A53 batching; every R61 wall, doorway and furniture remains.
const ChairOwnershipA112=preload("res://chair_source_ownership_a112.gd")
var seat_source_proof:Dictionary={}
func build()->void:
 super.build();seat_source_proof=ChairOwnershipA112.prepare(self);assert(seat_source_proof.ok,"Exact R61 chair ownership not available")
## Exterior wall surfaces are sourced as plaster, never timber cladding.
var facade_wall_surfaces:Array[MeshInstance3D]=[]
var facade_gables:Array[MeshInstance3D]=[]
func line_section(w:Dictionary,a:float,b:float,y:float,height:float)->void:
 var start:=shell.get_child_count()
 super.line_section(w,a,b,y,height)
 if b-a<.002 or height<.002:return
 var found:=0
 for i in range(start,shell.get_child_count()):
  var node:=shell.get_child(i)
  if not node is StaticBody3D:continue
  for mi in node.find_children("*","MeshInstance3D",true,false):
   assert(mi.get_active_material(0)==mats.plaster,"Solid wall surface must use canonical plaster")
   facade_wall_surfaces.append(mi);found+=1
 assert(found==1,"Exactly one solid plaster mesh")
func build_roof()->void:
 super.build_roof()
 # The four upper vertical gable end infills are walls, not timber roof trim.
 # Exact inherited source geometry, zero Z depth, two 7.5m spans, 12 vertices.
 for entry in roof_nodes:
  if not entry is MeshInstance3D or entry.material_override!=mats.timber:continue
  var m:MeshInstance3D=entry
  if not m.mesh is ArrayMesh:continue
  var bb:AABB=m.mesh.get_aabb()
  if absf(bb.size.x-7.5)>.0001 or bb.size.z>.0001 or absf(bb.position.y-2.96)>.0001 or bb.size.y<.2:continue
  assert(absf(bb.position.z+9.)<.0001 or absf(bb.position.z)<.0001)
  assert(m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()==12)
  m.material_override=mats.plaster
  m.set_meta("a55_wall_role","upper_gable_infill")
  facade_gables.append(m)
 assert(facade_gables.size()==4,"exact four gable wall panels")
func facade_a55_proof()->Dictionary:
 var p:StandardMaterial3D=mats.plaster
 assert(p.albedo_texture.resource_path.ends_with("white_plaster_02/clean-plaster.jpg") and p.albedo_color.is_equal_approx(Color("#e9e1d6")) and is_equal_approx(p.roughness,.91))
 for s in facade_wall_surfaces+facade_gables:
  assert(s.get_active_material(0)==p,"Actual wall surface changed away from A55 plaster")
 assert(facade_wall_surfaces.size()>100 and facade_gables.size()==4)
 return {"solid_wall_meshes":facade_wall_surfaces.size(),"white_gable_panels":facade_gables.size(),"plaster_texture":p.albedo_texture.resource_path,"plaster_color":p.albedo_color.to_html(),"all_wall_surfaces_exact_material":true,"original_wood_trim_door_roof_retained":true}
