extends RefCounted
class_name CropA44Material
static func adapt(root:Node3D,height:float,animated:bool=true)->int:
 var nodes:Array[Node]=root.find_children("*","MeshInstance3D",true,false);if root is MeshInstance3D:nodes.push_front(root)
 var count:int=0
 for n in nodes:
  for i in range(n.mesh.get_surface_count()):
   var src:=n.mesh.surface_get_material(i) as StandardMaterial3D
   if not src or not src.albedo_texture:continue
   var m:=ShaderMaterial.new();m.shader=preload("res://crop_a44_leaf.gdshader")
   m.set_shader_parameter("albedo_map",src.albedo_texture);m.set_shader_parameter("normal_map",src.normal_texture);m.set_shader_parameter("source_tint",src.albedo_color)
   m.set_shader_parameter("use_alpha",src.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR);m.set_shader_parameter("alpha_cutoff",src.alpha_scissor_threshold);m.set_shader_parameter("use_normal",src.normal_enabled and src.normal_texture!=null)
   m.set_shader_parameter("source_height",height);m.set_shader_parameter("wind_strength",.35 if animated else 0.)
   n.set_surface_override_material(i,m);count+=1
 return count
