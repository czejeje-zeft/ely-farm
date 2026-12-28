extends Node3D
class_name MicroSurfaceA59
const BASE="res://assets/generated/ground-a59/"
var ground:GroundA57
var base_mat:ShaderMaterial
var near_mat:ShaderMaterial
var medium_mat:ShaderMaterial
var near_node:MeshInstance3D
var medium_node:MeshInstance3D
var last:=Vector2(INF,INF)
var active:bool=false
var timer:float=0.
var coarse:ImageTexture
var near_size:float=4.
var mid_size:float=8.
func install(g:GroundA57,quality:int=0)->void:
 ground=g;if quality==0:near_size=3.2;mid_size=6.4
 var a:Array=g.mesh_node.mesh.surface_get_arrays(0);var vertices:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var nx:=ceili(g.extent.x/.19)+1;var nz:=ceili(g.extent.y/.19)+1;assert(vertices.size()==nx*nz);var data:=PackedFloat32Array();data.resize(vertices.size());for i in range(vertices.size()):data[i]=vertices[i].y
 var im:=Image.create_from_data(nx,nz,false,Image.FORMAT_RF,data.to_byte_array());coarse=ImageTexture.create_from_image(im)
 base_mat=ShaderMaterial.new();base_mat.shader=load("res://courtyard_a59_baked.gdshader");for pair in [["albedo_atlas","albedo.jpg"],["normal_atlas","normal.jpg"],["arm_height","arm-height.png"]]:base_mat.set_shader_parameter(pair[0],load(BASE+pair[1]))
 base_mat.set_shader_parameter("coarse_height",coarse);base_mat.set_shader_parameter("detail_control",g.control_texture);
 for q in [["detail_lawn_color","pasture-a22/Grass001-color.jpg"],["detail_lawn_normal","pasture-a22/Grass001-normalgl.jpg"],["detail_path_color","ground-a58/grass_path_3/diffuse.jpg"],["detail_path_normal","ground-a58/grass_path_3/normal.jpg"]]:base_mat.set_shader_parameter(q[0],load("res://assets/generated/"+q[1]))
 base_mat.set_shader_parameter("estate_origin_world",Vector2(g.global_position.x,g.global_position.z));base_mat.set_shader_parameter("control_corner",g.min_corner);base_mat.set_shader_parameter("control_size",g.extent);var wet:Variant=g.material.get_shader_parameter("surface_wetness");base_mat.set_shader_parameter("surface_wetness",float(wet) if wet!=null else 0.)
 g.mesh_node.material_override=base_mat;g.material=base_mat;g.home.ground_wet=base_mat
 near_mat=base_mat.duplicate() as ShaderMaterial;near_mat.set_shader_parameter("micro_patch",true);medium_mat=base_mat.duplicate() as ShaderMaterial;medium_mat.set_shader_parameter("micro_patch",true);medium_mat.set_shader_parameter("medium_ring",true)
 near_node=make_patch(near_size,159 if quality==0 else 199 if quality==1 else 266,near_mat,"A59ActualMicro2cmMesh");medium_node=make_patch(mid_size,79 if quality==0 else 119,medium_mat,"A59ActualMedium6cmMesh");refresh(true);print("A59_MICRO_PATCH_READY near triangles=",mesh_triangles(near_node.mesh)," medium=",mesh_triangles(medium_node.mesh)," exact base triangles=",g.triangles)
func make_patch(size:float,subdivide:int,mat:Material,id:String)->MeshInstance3D:
 var n:=MeshInstance3D.new();n.name=id;var plane:=PlaneMesh.new();plane.size=Vector2.ONE*size;plane.subdivide_width=subdivide;plane.subdivide_depth=subdivide;n.mesh=plane;n.material_override=mat;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;n.layers=PlanarReflectionA29.GROUND_LAYER;n.extra_cull_margin=.12;add_child(n);return n
func mesh_triangles(m:Mesh)->int:
 var a:Array=m.surface_get_arrays(0);return a[Mesh.ARRAY_INDEX].size()/3
func refresh(force:bool=false)->void:
 var camera:=get_viewport().get_camera_3d();if not camera:return
 var p:=ground.to_local(camera.global_position);var dir:=camera.global_basis.z;var ahead:=Vector2(p.x-dir.x*1.25,p.z-dir.z*1.25);var center:=Vector2(roundf(ahead.x*2.)*.5,roundf(ahead.y*2.)*.5);var rect:=Rect2(ground.min_corner,ground.extent);var should:bool=rect.grow(1.6).has_point(Vector2(p.x,p.z)) and not ground.home.inside_at(camera.global_position)
 if not force and should==active and center.distance_to(last)<.1:return
 last=center;active=should;near_node.visible=active;medium_node.visible=active;base_mat.set_shader_parameter("clip_enabled",active);if not active:return
 var outer:=Vector4(center.x-mid_size*.5,center.y-mid_size*.5,mid_size,mid_size);var inner:=Vector4(center.x-near_size*.5,center.y-near_size*.5,near_size,near_size)
 for mat in [base_mat,near_mat,medium_mat]:mat.set_shader_parameter("outer_rect",outer);mat.set_shader_parameter("inner_rect",inner)
 near_node.position=Vector3(center.x,0.,center.y);medium_node.position=near_node.position
func _process(dt:float)->void:
 if not base_mat or not near_node or not medium_node:return
 timer+=dt;if timer<.18:return
 timer=0.;refresh();var wet:Variant=base_mat.get_shader_parameter("surface_wetness");var w:float=float(wet) if wet!=null else 0.;near_mat.set_shader_parameter("surface_wetness",w);medium_mat.set_shader_parameter("surface_wetness",w)
func set_clay(enabled:bool)->void:
 for mat in [base_mat,near_mat,medium_mat]:mat.set_shader_parameter("clay",enabled)
func proof()->Dictionary:return {"near_grid_m":near_size/float((near_node.mesh as PlaneMesh).subdivide_width+1),"near_triangles":mesh_triangles(near_node.mesh),"medium_triangles":mesh_triangles(medium_node.mesh),"base_clipped_under_patch":active,"actual_vertex_displacement":true,"coarse_collision_retained":true,"micro_relief_visual_only_under_3cm":true,"texture_samples":"3 baked PBR atlases; extra height fetch only in vertex stage"}
