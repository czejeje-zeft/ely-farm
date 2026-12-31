extends SceneTree
# Exact raw Island02 ECO import in existing isolated source texture project.
# This is an API/material identity witness, NOT actual gameplay or renderer proof.
const P=preload("res://shared_policy_fixture_worker.gd")
func _initialize()->void:
 call_deferred("run")
func run()->void:
 var p:=P.new()
 var path:="res://assets/generated/tree-a26/island_tree_02-eco.glb"
 var model:PackedScene=load(path)
 assert(model)
 var owner:=model.instantiate();root.add_child(owner)
 var meshes:=owner.find_children("*","MeshInstance3D",true,false)
 assert(meshes.size()==1)
 var mesh:MeshInstance3D=meshes[0]
 assert(mesh.mesh.get_surface_count()==3)
 var roles:Dictionary={};var rows:Array=[]
 for i in range(3):
  var original:=mesh.get_active_material(i) as StandardMaterial3D
  var d:=p.descriptor(path,original.resource_name)
  roles[d.role]=d
  # Apply existing tree_a26 attach_root behavior to isolated source only,
  # not asserted to be native world owner.
  if d.role=="leaf":
   original.backlight_enabled=true;original.backlight=Color(.12,.20,.09)
   original.alpha_antialiasing_mode=BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
   original.alpha_antialiasing_edge=.20
  var q:=p.near_material(original,d,P.SOURCE_MODE)
  var q2:=p.near_material(original,d,P.REVIEW_MODE)
  for k in ["albedo_texture","normal_texture","roughness_texture","metallic_texture","ao_texture","albedo_color","normal_scale","roughness","uv1_scale","uv1_offset","transparency","alpha_scissor_threshold","alpha_antialiasing_mode","alpha_antialiasing_edge","shading_mode","backlight_enabled","backlight","cull_mode","emission_enabled"]:
   assert(q.get(k)==original.get(k) and q2.get(k)==original.get(k),"Clone lost "+k)
  assert(q!=original and q2!=original and q2.metallic_specular>0. and q2.metallic_specular<q.metallic_specular)
  rows.append({"role":d.role,"physical":q.get_meta("world_light_policy"),"appearance":q2.get_meta("world_light_policy"),"original_specular":original.metallic_specular})
 var targets:=p.card_parameters(roles,P.REVIEW_MODE)
 assert(targets.effective_f0.x>0. and targets.effective_f0.y>0. and targets.effective_f0.z>0.)
 print("SHARED_POLICY_IMPORT_SOURCE_FIXTURE "+JSON.stringify({"source":path,"actual_world":false,"material_rows":rows,"card_parameters":targets}))
 quit(0)
