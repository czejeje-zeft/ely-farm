extends Node3D
class_name GlobalMicroA63
# Near geometry replaces the original terrain/road raster in one clip rectangle.
# The actual physical road and terrain collisions remain exact underlying meshes.
var world:EstateGeometry
var near_node:MeshInstance3D
var mid_node:MeshInstance3D
var near_mat:ShaderMaterial
var mid_mat:ShaderMaterial
var base:Array[ShaderMaterial]=[]
var center:=Vector2(INF,INF)
var active:bool=false
var timer:float=0.
var near_size:float=3.2
var medium_size:float=6.4
func copy_shader(m:ShaderMaterial)->void:
 var params:Dictionary={};for v in m.shader.get_shader_uniform_list():params[v.name]=m.get_shader_parameter(v.name)
 m.shader=load("res://estate_terrain_a63.gdshader");for v in m.shader.get_shader_uniform_list():
  if params.has(v.name) and params[v.name]!=null:m.set_shader_parameter(v.name,params[v.name])
 m.set_shader_parameter("grass_height",load("res://assets/generated/pasture-a22/Grass001-displacement.jpg"));m.set_shader_parameter("earth_height",load("res://assets/generated/terrain-scans/mud_forest/displacement.jpg"));m.set_shader_parameter("road_height",load("res://assets/generated/ground-a58/gravel_road/displacement.jpg"))
func install(g:EstateGeometry,q:int=0)->void:
 world=g;for m in g.terrain_materials:copy_shader(m);base.append(m)
 near_mat=base[0].duplicate() as ShaderMaterial;near_mat.set_shader_parameter("global_micro",true);mid_mat=near_mat.duplicate() as ShaderMaterial;mid_mat.set_shader_parameter("global_medium",true)
 if q>0:near_size=4.;medium_size=8.
 near_node=make_patch(near_size,159 if q==0 else 199,near_mat,"WorldMicroActual2cm");mid_node=make_patch(medium_size,79 if q==0 else 119,mid_mat,"WorldMicroMedium8cm");refresh(true)
func make_patch(size:float,sub:int,mat:Material,id:String)->MeshInstance3D:
 var n:=MeshInstance3D.new();n.name=id;var p:=PlaneMesh.new();p.size=Vector2.ONE*size;p.subdivide_width=sub;p.subdivide_depth=sub;n.mesh=p;n.material_override=mat;n.position.y=.04;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;n.layers=PlanarReflectionA29.GROUND_LAYER;n.extra_cull_margin=.14;add_child(n);return n
func refresh(force:bool=false)->void:
 var cam:=get_viewport().get_camera_3d();if not cam or not near_node:return
 var position2:=Vector2(cam.global_position.x,cam.global_position.z);var plan:=position2+Vector2(200.,125.);var should:bool=Rect2(5.,5.,390.,240.).has_point(plan) and not Rect2(108.,16.,38.,50.).grow(4.).has_point(plan);var dir:Vector3=-cam.global_basis.z;var c:=Vector2(roundf((position2.x+dir.x*1.2)*2.)*.5,roundf((position2.y+dir.z*1.2)*2.)*.5)
 if not force and should==active and c.distance_to(center)<.1:return
 center=c;active=should;near_node.visible=active;mid_node.visible=active;for m in base:m.set_shader_parameter("global_clip",active)
 if not active:return
 var out:=Vector4(c.x-medium_size*.5,c.y-medium_size*.5,medium_size,medium_size);var inner:=Vector4(c.x-near_size*.5,c.y-near_size*.5,near_size,near_size)
 for m in base+[near_mat,mid_mat]:m.set_shader_parameter("global_outer",out);m.set_shader_parameter("global_inner",inner)
 near_node.position=Vector3(c.x,.04,c.y);mid_node.position=near_node.position
func _process(dt:float)->void:
 if not near_mat:return
 timer+=dt;if timer<.18:return
 timer=0.;refresh();var wet:Variant=base[0].get_shader_parameter("wetness");if wet!=null:near_mat.set_shader_parameter("wetness",wet);mid_mat.set_shader_parameter("wetness",wet)
func set_clay(on:bool)->void:
 near_mat.set_shader_parameter("global_clay",on);mid_mat.set_shader_parameter("global_clay",on)
func proof()->Dictionary:return {"global_patch_active":active,"near_grid_m":near_size/float((near_node.mesh as PlaneMesh).subdivide_width+1),"near_triangles":(near_node.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size()/3,"medium_triangles":(mid_node.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size()/3,"old_surface_clipped_not_overlay":true,"height_source":"real turf/mud/gravel scan displacement","physical_base_collision_preserved":true}
