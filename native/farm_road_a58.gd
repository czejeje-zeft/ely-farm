extends Node3D
class_name FarmRoadA58
const BASE="res://assets/generated/ground-a58/"
const ROADS:Array=[Rect2(5,120,390,6),Rect2(135,60,5,60),Rect2(340,55,6,65)]
var height_map:Image
var triangles:int=0
var segments:int=0
var min_height:float=1.
var max_height:float=-1.
var chunks:Array[MeshInstance3D]=[]
var actual_roads:Array=[]
# Opt-in A128 exact canonical bake; only the registered original displacement image.
const BAKED_A128="res://assets/roads-a128/canonical-road.scn"
const HEIGHT_SHA_A128="f6b76e85b32c7da6cd46645ddd1e73a095e3403581ba2123e3da4793bec5ce6d"
var use_prebuilt_a128:bool=false
var used_prebuilt_a128:bool=false
var prebuilt_fallback_a128:String=""
func reject_prebuilt_a128(reason:String)->bool:
 prebuilt_fallback_a128=reason;print("A128_FALLBACK ",reason);return false
func try_prebuilt_a128(material:Material,collider:bool,roads:Array,origin:Vector2)->bool:
 if not collider or roads!=ROADS or origin!=Vector2(200.,125.) or not segments==0 or not chunks.is_empty():return reject_prebuilt_a128("noncanonical road request")
 if height_map.get_width()!=2048 or height_map.get_height()!=2048 or height_map.get_format()!=Image.FORMAT_L8:return reject_prebuilt_a128("imported height dimensions or format")
 var digest:=HashingContext.new();digest.start(HashingContext.HASH_SHA256);digest.update(height_map.get_data().slice(0,2048*2048))
 if digest.finish().hex_encode()!=HEIGHT_SHA_A128:return reject_prebuilt_a128("imported height pixels differ")
 if not ResourceLoader.exists(BAKED_A128,"PackedScene"):return reject_prebuilt_a128("bake not available")
 var scene:=load(BAKED_A128) as PackedScene
 if scene==null:return reject_prebuilt_a128("bake load failed")
 var root:=scene.instantiate() as Node3D
 if not root or root.get_child_count()!=30:
  if root:root.free()
  return reject_prebuilt_a128("bake root shape differs")
 for i in range(root.get_child_count()):
  var node:=root.get_child(i) as MeshInstance3D
  if not node or node.name!="PhysicalRuttedFarmLane%02d"%i or not node.mesh is ArrayMesh or node.get_child_count()!=1:
   root.free();return reject_prebuilt_a128("bake mesh or collision contract differs")
  var body:=node.get_child(0) as StaticBody3D
  if not body or body.get_child_count()!=1 or not body.get_child(0) is CollisionShape3D or not body.get_child(0).shape is ConcavePolygonShape3D:
   root.free();return reject_prebuilt_a128("bake mesh or collision contract differs")
 for node in root.get_children():
  clear_prebuilt_owner_a128(node)
  root.remove_child(node);add_child(node)
  node.mesh.surface_set_material(0,material);chunks.append(node)
 root.free()
 segments=30;triangles=119616;min_height=.002;max_height=.037470246822359
 for r:Rect2 in ROADS:actual_roads.append([r.position.x,r.position.y,r.size.x,r.size.y])
 used_prebuilt_a128=true
 print("A128_CANONICAL_ROAD_BAKE_USED ",segments," ",triangles)
 return true
func clear_prebuilt_owner_a128(n:Node)->void:
 n.owner=null
 for child in n.get_children():clear_prebuilt_owner_a128(child)
func load_height()->void:
 var t:Texture2D=load(BASE+"gravel_road/displacement.jpg");assert(t);height_map=t.get_image();if height_map.is_compressed():height_map.decompress()
func actual_height(wx:float,wz:float,road:Rect2)->float:
 var horizontal:bool=road.size.x>road.size.y;var across:float=(wz-road.position.y)/road.size.y if horizontal else (wx-road.position.x)/road.size.x;var edge:float=minf(across,1.-across);var tire:float=exp(-pow((across-.28)/.065,2.))+exp(-pow((across-.72)/.065,2.));var u:float=fposmod(wx*.5,1.);var v:float=fposmod(wz*.5,1.);var sample:float=height_map.get_pixel(mini(int(u*height_map.get_width()),height_map.get_width()-1),mini(int(v*height_map.get_height()),height_map.get_height()-1)).r
 var crown:float=.018*sin(PI*across);var relief:float=.004+.014*sample+crown-.012*tire+.002*sin(wx*1.4+wz*.7);return .002+maxf(.002,relief)*smoothstep(0.,.065,edge)
func mesh_segment(rect:Rect2,full:Rect2,material:Material,offset:Vector2)->ArrayMesh:
 var nx:=ceili(rect.size.x/.23);var nz:=ceili(rect.size.y/.23);var sx:float=rect.size.x/nx;var sz:float=rect.size.y/nz;var count:=(nx+1)*(nz+1);var v:=PackedVector3Array();v.resize(count);var normal:=PackedVector3Array();normal.resize(count);var uv:=PackedVector2Array();uv.resize(count);var tangents:=PackedFloat32Array();tangents.resize(count*4);var idx:=PackedInt32Array();idx.resize(nx*nz*6)
 for z in range(nz+1):
  for x in range(nx+1):
   var id:=z*(nx+1)+x;var wx:float=rect.position.x+x*sx;var wz:float=rect.position.y+z*sz;var h:float=actual_height(wx,wz,full);var dx:float=(actual_height(wx+sx,wz,full)-actual_height(wx-sx,wz,full))/(sx*2.);var dz:float=(actual_height(wx,wz+sz,full)-actual_height(wx,wz-sz,full))/(sz*2.);v[id]=Vector3(wx-offset.x,h,wz-offset.y);normal[id]=Vector3(-dx,1.,-dz).normalized();uv[id]=Vector2(wx,wz)*.5;var t:=Vector3(1.,dx,0.).normalized();tangents[id*4]=t.x;tangents[id*4+1]=t.y;tangents[id*4+2]=0.;tangents[id*4+3]=-1.;min_height=minf(min_height,h);max_height=maxf(max_height,h)
 var k:int=0;for z in range(nz):
  for x in range(nx):
   var a:=z*(nx+1)+x;var b:=a+1;var c:=a+nx+1;var d:=c+1;for j in [a,b,c,b,d,c]:idx[k]=j;k+=1
 var arr:Array=[];arr.resize(Mesh.ARRAY_MAX);arr[Mesh.ARRAY_VERTEX]=v;arr[Mesh.ARRAY_NORMAL]=normal;arr[Mesh.ARRAY_TEX_UV]=uv;arr[Mesh.ARRAY_TANGENT]=tangents;arr[Mesh.ARRAY_INDEX]=idx;var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr);mesh.surface_set_material(0,material);triangles+=nx*nz*2;return mesh
func build(material:Material,collider:bool=true,roads:Array=ROADS,origin:Vector2=Vector2(200.,125.))->void:
 load_height()
 if use_prebuilt_a128 and try_prebuilt_a128(material,collider,roads,origin):return
 for r:Rect2 in roads:
  actual_roads.append([r.position.x,r.position.y,r.size.x,r.size.y])
  var hor:bool=r.size.x>r.size.y;var length:float=r.size.x if hor else r.size.y;var n:=ceili(length/18.);var step:float=length/n
  for i in range(n):
   var rect:=Rect2(r.position+Vector2(i*step,0.),Vector2(step,r.size.y)) if hor else Rect2(r.position+Vector2(0.,i*step),Vector2(r.size.x,step));var center:=rect.get_center();var mesh:=MeshInstance3D.new();mesh.mesh=mesh_segment(rect,r,material,center);mesh.name="PhysicalRuttedFarmLane%02d"%segments;mesh.position=Vector3(center.x-origin.x,.04,center.y-origin.y);mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;mesh.visibility_range_end=85.;mesh.visibility_range_end_margin=5.;add_child(mesh);if collider:mesh.create_trimesh_collision()
   chunks.append(mesh);segments+=1
 print("A58_PHYSICAL_ROADS segments ",segments," triangles ",triangles," relief ",max_height-min_height)
func proof()->Dictionary:return {"segments":segments,"triangles":triangles,"relief_range_m":[min_height,max_height],"rectangles":actual_roads,"physical_collision":chunks.size()>0 and chunks[0].get_child_count()>0}
func configure_material(m:ShaderMaterial,shader_path:String,prefix:String,group:String)->void:
 var values:Dictionary={};for u in m.shader.get_shader_uniform_list():values[u.name]=m.get_shader_parameter(u.name)
 m.shader=load(shader_path);for u in m.shader.get_shader_uniform_list():
  if values.has(u.name) and values[u.name]!=null:m.set_shader_parameter(u.name,values[u.name])
 for q in [["color","diffuse.jpg"],["normal","normal.jpg"],["rough","roughness.jpg"],["ao","ao.jpg"]]:m.set_shader_parameter(prefix+q[0],load(BASE+group+"/"+q[1]))

func remove_old_overlays(world:EstateGeometry)->int:
 # A50 explicitly adds two .064m planes above terrain. Keeping these causes
 # the new scan to peek through only at the road crown (actual rejected A58 test).
 var removed:int=0;for n in world.get_children():
  if not n is MeshInstance3D or not n.mesh is PlaneMesh:continue
  var size:Vector2=n.mesh.size;var pos:Vector3=n.position
  if (absf(size.x-390.)<.01 and absf(size.y-6.)<.01 and absf(pos.z+2.)<.05) or (absf(size.x-5.)<.01 and absf(size.y-55.2)<.01 and absf(pos.x+62.5)<.05):
   if absf(pos.y-.064)<.005:n.hide();removed+=1
 print("A58_EXACT_OLD_ROAD_OVERLAYS_HIDDEN ",removed);return removed
