extends GreenhouseA16Builder
class_name GreenhouseA33Builder
# Actual same reviewed source geometry, material/color correction per bay.
# Duplicate resource once per source mesh so four bays cannot multiply tint.
var bay_index:int=0
var revised_meshes:Dictionary={}
var revised_leaf_materials:int=0
func populate_crops()->void:
 rng.seed=16106+bay_index*1017
 super.populate_crops()
func revise(mesh:Mesh)->Mesh:
 if revised_meshes.has(mesh):return revised_meshes[mesh]
 var next:=mesh.duplicate() as Mesh
 for i in range(next.get_surface_count()):
  var src:=next.surface_get_material(i) as StandardMaterial3D
  if src==null:continue
  if src.transparency!=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:continue
  var m:=src.duplicate() as StandardMaterial3D
  # Source textures remain; suppress overly luminous green backlight
  # visible in A32 without darkening fruit/stems or applying fake details.
  m.albedo_color=src.albedo_color*Color(.72,.74,.70,1.)
  m.backlight_enabled=true;m.backlight=Color(.075,.115,.045)
  m.roughness=.72;m.metallic_specular=.18
  next.surface_set_material(i,m);revised_leaf_materials+=1
 revised_meshes[mesh]=next;return next
func build(with_plants:bool)->void:
 super.build(with_plants)
 film.set_shader_parameter("opacity",.31)
 film.set_shader_parameter("film_tint",Color("#d1ddda"))
 steel.roughness=.49;steel.albedo_color=Color("#879696")
 if not with_plants:return
 for n in crops.find_children("*","MultiMeshInstance3D",true,false):
  n.multimesh.mesh=revise(n.multimesh.mesh)
 if harvest.visual:
  for n in harvest.visual.find_children("*","MeshInstance3D",true,false):
   n.mesh=revise(n.mesh)
  if harvest.visual is MeshInstance3D:harvest.visual.mesh=revise(harvest.visual.mesh)
