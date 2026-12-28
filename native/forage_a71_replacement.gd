extends RefCounted
const F=preload("res://forage_a68_patch.gd")
var mats:Array[ShaderMaterial]=[]
func apply(crops:CropFieldA47)->Dictionary:
 var sites:int=crops.source_count;var rows:int=crops.rows.size()
 if not crops.rendered:return {"canonical_points":sites,"logical_rows":rows,"headless_visual_skip":true}
 var bounds:AABB;var tris:Array=[];var key:="meadow-grass-patch"
 for l in range(3):
  var r:Array=crops.batches[key+"-"+str(l)];var mm:MultiMesh=r[0];var tx:Transform3D=r[1];var old:AABB=tx*mm.mesh.get_aabb();if l==0:bounds=old
  var new_mesh:=F.make(0,l);var a:=new_mesh.get_aabb();var scale:Vector3=bounds.size/a.size;var t:=Transform3D(Basis.from_scale(scale),bounds.position-a.position*scale)
  var m:=F.material(l,true);mats.append(m);new_mesh.surface_set_material(0,m);mm.mesh=new_mesh;r[1]=t;tris.append(new_mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()/3)
  var measured:AABB=t*new_mesh.get_aabb();assert(measured.position.distance_to(bounds.position)<.001 and measured.size.distance_to(bounds.size)<.001)
 for side in ["front","side"]:
  var r:Array=crops.batches[key+"-3-"+side];var mm:MultiMesh=r[0];var old:QuadMesh=mm.mesh;var q:=QuadMesh.new();q.size=Vector2(bounds.size.x if side=="front" else bounds.size.z,bounds.size.y);var m:=ShaderMaterial.new();m.shader=preload("res://forage_a70_card.gdshader");m.set_shader_parameter("color_map",load("res://assets/forage-a71/forage-"+side+".png"));q.material=m
  crops.card_mats.erase(old.material);crops.card_mats.append(m);mm.mesh=q;r[1]=Transform3D(Basis(Vector3.UP,PI*.5 if side=="side" else 0.),bounds.get_center())
 crops.candidate_triangle_counts[key]=tris;crops.refresh();assert(crops.source_count==sites and crops.rows.size()==rows)
 return {"canonical_points":sites,"logical_rows":rows,"target_bounds_m":str(bounds),"actual_triangles":tris,"preserved_original_footprint":true,"actual_two_view_impostors":true}
func climate(sample:Dictionary)->void:
 for m in mats:m.set_shader_parameter("wetness",sample.wetness);m.set_shader_parameter("wind_strength",.48+float(sample.wind)*.7)
