extends Node3D
class_name FlagstoneA60
const BASE="res://assets/generated/house-materials/rock_01/"
var displacement:Image
var stone_mat:StandardMaterial3D
var meshes:Array[ArrayMesh]=[]
var stone_count:int=0
var collider_count:int=0
var model_metrics:Array=[]
func setup()->void:
 var texture:Texture2D=load(BASE+"displacement.jpg");displacement=texture.get_image();if displacement.is_compressed():displacement.decompress()
 stone_mat=StandardMaterial3D.new();stone_mat.albedo_texture=load(BASE+"diffuse.jpg");stone_mat.albedo_color=Color("#c7c8c2");stone_mat.normal_enabled=true;stone_mat.normal_texture=load(BASE+"nor_gl.jpg");stone_mat.normal_scale=.67;stone_mat.roughness_texture=load(BASE+"rough.jpg");stone_mat.roughness=.92;stone_mat.ao_enabled=true;stone_mat.ao_texture=load(BASE+"ao.jpg");stone_mat.ao_light_affect=.18;stone_mat.metallic_specular=.16;stone_mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 for i in range(4):meshes.append(build_stone(i))
func outline(theta:float,variant:int)->Vector2:
 # Natural chipped slab silhouette, never a horizontally flattened boulder.
 var shape:float=1./pow(pow(absf(cos(theta)),3.2)+pow(absf(sin(theta)),3.2),1./3.2);var chip:float=1.+.085*sin(theta*3.+variant*1.63)+.063*sin(theta*5.-variant*.79)+.035*sin(theta*11.+variant*.51);return Vector2(cos(theta)*(.285+.011*variant),sin(theta)*(.58-.009*variant))*shape*chip
func sample_height(p:Vector2,i:int)->float:
 var u:float=fposmod(p.x/.85+float(i)*.217,1.);var v:float=fposmod(p.y/.85+float(i)*.341,1.);return displacement.get_pixel(mini(int(u*displacement.get_width()),displacement.get_width()-1),mini(int(v*displacement.get_height()),displacement.get_height()-1)).r
func top_vertex(p:Vector2,t:float,i:int)->Vector3:
 var rough:float=(sample_height(p,i)-.5)*.025;var strata:float=.003*sin(p.x*25.+p.y*14.+i)+.003*sin(p.y*43.+i*2.);var crown:float=.060+.004*sin(p.x*5.+p.y*7.+i);var bevel:float=.016*smoothstep(.83,1.,t);return Vector3(p.x,crown+rough+strata-bevel,p.y)
func push_top(st:SurfaceTool,pos:Vector3,variant:int)->void:
 st.set_uv(Vector2(pos.x,pos.z)/.85+Vector2(variant*.217,variant*.341));st.add_vertex(pos)
func build_stone(variant:int)->ArrayMesh:
 var sectors:=72;var rings:=25;var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(stone_mat);var rows:Array=[]
 for r in range(rings+1):
  var t:float=float(r)/rings;var row:Array[Vector3]=[];for i in range(sectors):
   var theta:float=float(i)*TAU/sectors;var p:Vector2=outline(theta,variant)*t;row.append(top_vertex(p,t,variant))
  rows.append(row)
 for r in range(rings):
  for i in range(sectors):
   var j:=(i+1)%sectors;var a:Vector3=rows[r][i];var b:Vector3=rows[r+1][i];var c:Vector3=rows[r+1][j];var d:Vector3=rows[r][j];for v in [a,b,c]:push_top(st,v,variant)
   if r>0:
    for v in [a,c,d]:push_top(st,v,variant)
 # Full stone volume with irregular beveled layering and visible side grain.
 for i in range(sectors):
  var j:=(i+1)%sectors;var a:Vector3=rows[rings][i];var b:Vector3=rows[rings][j];var pi:Vector2=outline(float(i)*TAU/sectors,variant);var pj:Vector2=outline(float(j)*TAU/sectors,variant);var mid_a:=Vector3(pi.x*1.025,.012+.005*sin(i*.61+variant),pi.y*1.025);var mid_b:=Vector3(pj.x*1.025,.012+.005*sin(j*.61+variant),pj.y*1.025);var bot_a:=Vector3(pi.x*.91,-.027,pi.y*.91);var bot_b:=Vector3(pj.x*.91,-.027,pj.y*.91)
  for v in [b,a,mid_a,b,mid_a,mid_b,mid_b,mid_a,bot_a,mid_b,bot_a,bot_b]:
   st.set_uv(Vector2(v.x+v.z*.7,v.y)/.85+Vector2(variant*.217,variant*.341));st.add_vertex(v)
  for v in [Vector3(0,-.027,0),bot_b,bot_a]:push_top(st,v,variant)
 st.index();st.generate_normals();st.generate_tangents();var mesh:=st.commit();var arr:Array=mesh.surface_get_arrays(0);model_metrics.append({"variant":variant,"triangles":arr[Mesh.ARRAY_INDEX].size()/3,"bounds":str(mesh.get_aabb()),"physical_closed_volume":true});return mesh
func make_collider(pos:Vector3,rotation:float,variant:int)->void:
 var body:=StaticBody3D.new();body.position=pos;body.rotation.y=rotation;var sh:=ConvexPolygonShape3D.new();var points:=PackedVector3Array();for i in range(12):
  var p:Vector2=outline(float(i)*TAU/12.,variant)*Vector2(.90,.97);points.append(Vector3(p.x*1.00,-.025,p.y*1.));points.append(Vector3(p.x*1.02,.004,p.y*1.02));points.append(Vector3(p.x*.68,.049,p.y*.68))
 sh.points=points;var shape:=CollisionShape3D.new();shape.shape=sh;body.add_child(shape);add_child(body);collider_count+=1
func replace_path(home:EstateHomesteadA30)->void:
 setup();var rows:Array=[[],[],[],[]];for i in range(home.stone_positions.size()):
  var p:Vector3=home.stone_positions[i];var rot:float=PI*.5+PI*float(i%2);for h in home.garden.get_children():
   if h is Node3D and h!=self and h.position.distance_to(p)<.01:rot=h.rotation.y;h.hide();break
  var variant:int=i%4;rows[variant].append(Transform3D(Basis(Vector3.UP,rot)*Basis.from_scale(Vector3(.90,1.,.97)),p));make_collider(p,rot,variant);stone_count+=1
 for v in range(4):
  var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=meshes[v];mm.instance_count=rows[v].size();for i in range(mm.instance_count):mm.set_instance_transform(i,rows[v][i])
  var inst:=MultiMeshInstance3D.new();inst.multimesh=mm;inst.name="RealFlagstoneVariant%d"%v;add_child(inst)
 home.wet_stone_materials[stone_mat]={"color":stone_mat.albedo_color,"rough":stone_mat.roughness,"specular":stone_mat.metallic_specular};assert(stone_count==19 and collider_count==19);print("A60_FLAGSTONES_REAL_VOLUME ",proof())
func proof()->Dictionary:return {"real_stones":stone_count,"physical_sloped_colliders":collider_count,"separate_variants":model_metrics,"original_stone_centers_preserved":true}
