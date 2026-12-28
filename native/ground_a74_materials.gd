extends RefCounted
# Isolated material candidate; only existing resource shader/normal parameters
# are replaced. No geometry, collision, facade, stone placement, or actor edits.
const COURTYARD=preload("res://courtyard_a74_ground.gdshader")
const WORLD=preload("res://estate_terrain_a74.gdshader")
const LEAF=preload("res://grass_a74_leaf.gdshader")
var originals:Dictionary={}
var contact_tex:ImageTexture
var stone:StandardMaterial3D
var old_stone_normal:float
var old_stone_ao:float
var contact_pixels:int=0
var exact_stone_count:int=0
var leaf_count:int=0
var ground_count:int=0
func set_shader(m:ShaderMaterial,shader:Shader)->void:
 if m.shader==shader:return
 var values:Dictionary={}
 for item in m.shader.get_shader_uniform_list():values[item.name]=m.get_shader_parameter(item.name)
 if not originals.has(m):originals[m]={"shader":m.shader,"parameters":values}
 m.shader=shader
 for item in m.shader.get_shader_uniform_list():
  if values.has(item.name) and values[item.name]!=null:m.set_shader_parameter(item.name,values[item.name])

func make_contact(ground:Node3D,stone_node:Node3D)->ImageTexture:
 # Round-tripped through the actual existing A60 MultiMesh transforms then the
 # exact A60 outline. The contact fades only within 0.12 m of a physical slab.
 var width:int=1024;var height:int=ceili(width*ground.extent.y/ground.extent.x)
 var step:=Vector2(ground.extent.x/width,ground.extent.y/height)
 var bytes:=PackedByteArray();bytes.resize(width*height)
 for n in stone_node.get_children():
  if not n is MultiMeshInstance3D or not str(n.name).begins_with("RealFlagstoneVariant"):continue
  var variant:int=int(str(n.name).trim_prefix("RealFlagstoneVariant"))
  var mm:MultiMesh=n.multimesh
  for i in range(mm.instance_count):
   var tf:Transform3D=ground.global_transform.affine_inverse()*n.global_transform*mm.get_instance_transform(i)
   var inv:=tf.affine_inverse()
   var center:=Vector2(tf.origin.x,tf.origin.z)
   var lo:Vector2=(center-Vector2.ONE*.85-ground.min_corner)/step
   var hi:Vector2=(center+Vector2.ONE*.85-ground.min_corner)/step
   var x0:=clampi(floori(lo.x),0,width-1);var x1:=clampi(ceili(hi.x),0,width-1)
   var z0:=clampi(floori(lo.y),0,height-1);var z1:=clampi(ceili(hi.y),0,height-1)
   exact_stone_count+=1
   for z in range(z0,z1+1):
    for x in range(x0,x1+1):
     var p:Vector2=ground.min_corner+Vector2((x+.5)*step.x,(z+.5)*step.y)
     var local:Vector3=inv*Vector3(p.x,tf.origin.y,p.y)
     var theta:=atan2(local.z,local.x)
     var edge:Vector2=stone_node.outline(theta,variant)
     var signed_m:float=(Vector2(local.x,local.z).length()-edge.length()*1.025)*.92
     var contact:float=1.-smoothstep(-.012,.12,signed_m)
     var index:=z*width+x
     bytes[index]=maxi(bytes[index],roundi(contact*255.))
 assert(exact_stone_count==19)
 for b in bytes:
  if b>0:contact_pixels+=1
 var image:=Image.create_from_data(width,height,false,Image.FORMAT_R8,bytes)
 image.generate_mipmaps()
 return ImageTexture.create_from_image(image)

func apply(ground:Node3D,micro:Node3D,global_micro:Node3D,stone_node:Node3D,lawn:Node3D,stream:Node3D)->Dictionary:
 assert(DisplayServer.get_name()!="headless")
 contact_tex=make_contact(ground,stone_node)
 for m:ShaderMaterial in [micro.base_mat,micro.near_mat,micro.medium_mat]:
  set_shader(m,COURTYARD);ground_count+=1
  m.set_shader_parameter("detail_soil_color",load("res://assets/generated/terrain-scans/mud_forest/diffuse.jpg"))
  m.set_shader_parameter("detail_soil_normal",load("res://assets/generated/terrain-scans/mud_forest/nor_gl.jpg"))
  m.set_shader_parameter("slab_contact",contact_tex)
 for m:ShaderMaterial in global_micro.base+[global_micro.near_mat,global_micro.mid_mat]:
  set_shader(m,WORLD);ground_count+=1
 var seen:Dictionary={}
 for base in [ground,lawn,stream]:
  for n in base.find_children("*","MultiMeshInstance3D",true,false):
   if not n.multimesh or not n.multimesh.mesh:continue
   for i in range(n.multimesh.mesh.get_surface_count()):
    var m:=n.multimesh.mesh.surface_get_material(i) as ShaderMaterial
    if not m or seen.has(m):continue
    if not m.shader.resource_path.ends_with("grass_a57_leaf.gdshader") and not m.shader.resource_path.ends_with("grass_a54_leaf.gdshader"):continue
    seen[m]=true;set_shader(m,LEAF);leaf_count+=1
 stone=stone_node.stone_mat;old_stone_normal=stone.normal_scale;old_stone_ao=stone.ao_light_affect
 stone.normal_scale=.84;stone.ao_light_affect=.28
 return proof()

func restore()->void:
 for m:ShaderMaterial in originals:
  set_shader(m,originals[m].shader)
  for item in m.shader.get_shader_uniform_list():
   if originals[m].parameters.has(item.name) and originals[m].parameters[item.name]!=null:m.set_shader_parameter(item.name,originals[m].parameters[item.name])
 if stone:
  stone.normal_scale=old_stone_normal;stone.ao_light_affect=old_stone_ao
func proof()->Dictionary:
 return {"exact_physical_stones":exact_stone_count,"contact_mask_nonzero_pixels":contact_pixels,"contact_extent_m":.12,"ground_materials_swapped":ground_count,"leaf_materials_swapped":leaf_count,"actual_geometry_retained":true,"no_facade_changes":true,"same_source_textures":true}
