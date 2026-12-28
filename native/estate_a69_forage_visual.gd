extends "res://estate_a66.gd"
const F=preload("res://forage_a68_patch.gd")
var records69:Array=[]
var patch_proof:Dictionary={}
var refined:bool=false
var card_review:String="review2"
func a33_path()->String:return "user://elyfarm-a69-forage-review.json"
func _ready()->void:
 await super._ready()
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/forage-a69/compatibility");DirAccess.make_dir_recursive_absolute(out_a30);climate.running=false;climate_director.process_mode=Node.PROCESS_MODE_DISABLED;player.set_pov(false);call_deferred("review69")
func capture69(s:Dictionary,tag:String)->void:
 set_time_a55(1935.);await staged_view(s.at,s.target);lawn_a54.refresh(true);stream_a54.refresh(true);gm66.refresh(true);gravel66.refresh(true);(geometry as EstateGeometryA47).source_crops.refresh()
 var row:=await measure(s.id,tag);row["crops"]=(geometry as EstateGeometryA47).source_crops.metrics();row["msaa"]=get_viewport().msaa_3d;row["resolution_scale"]=get_viewport().scaling_3d_scale;row["screen_space_aa"]=get_viewport().screen_space_aa;records69.append(row)
func replace69()->void:
 var crops:CropFieldA47=(geometry as EstateGeometryA47).source_crops;var bounds:AABB;var tris:Array=[]
 var key:="meadow-grass-patch"
 for l in range(3):
  var r:Array=crops.batches[key+"-"+str(l)];var mm:MultiMesh=r[0];var tx:Transform3D=r[1];var old:AABB=tx*mm.mesh.get_aabb();if l==0:bounds=old
  var new_mesh:=F.make(0,l);var a:=new_mesh.get_aabb();var scale:Vector3=bounds.size/a.size;var t:=Transform3D(Basis.from_scale(scale),bounds.position-a.position*scale)
  new_mesh.surface_set_material(0,F.material(l,refined));mm.mesh=new_mesh;r[1]=t;tris.append(new_mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()/3)
 for side in ["front","side"]:
  var r:Array=crops.batches[key+"-3-"+side];var mm:MultiMesh=r[0];var old:QuadMesh=mm.mesh;var q:=QuadMesh.new();q.size=Vector2(bounds.size.x if side=="front" else bounds.size.z,bounds.size.y);var mat:ShaderMaterial=old.material.duplicate();var p:=ProjectSettings.globalize_path("res://../qa/quality/M1/forage-a68/"+card_review+"/card-"+side+"-cropped.png");var img:=Image.load_from_file(p);assert(img and not img.is_empty());if refined:mat.shader=preload("res://forage_a70_card.gdshader")
  mat.set_shader_parameter("color_map",ImageTexture.create_from_image(img));q.material=mat;mm.mesh=q;r[1]=Transform3D(Basis(Vector3.UP,PI*.5 if side=="side" else 0.),bounds.get_center());crops.card_mats.append(mat)
 crops.candidate_triangle_counts[key]=tris;crops.refresh();patch_proof={"canonical_points":crops.source_count,"logical_rows":crops.rows.size(),"target_bounds_m":str(bounds),"actual_triangles":tris,"preserved_original_footprint":true,"actual_two_view_impostors":true}
func review69()->void:
 var sites=[{"id":"forage-edge","at":Vector2(123.,127.),"target":geometry.v(125.,130.,.25)},{"id":"forage-panorama","at":Vector2(120.,123.),"target":geometry.v(170.,144.,1.)},{"id":"courtyard","at":Vector2(124.,44.),"target":geometry.v(130.,29.,1.3)}]
 for s in sites:await capture69(s,"baseline-eco")
 replace69()
 for s in sites:await capture69(s,"new-forage-eco")
 get_viewport().screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
 for s in sites:await capture69(s,"new-forage-fxaa")
 get_viewport().screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED;get_viewport().msaa_3d=Viewport.MSAA_2X
 for s in sites:await capture69(s,"new-forage-msaa2")
 assert(lights_a55.fixture_count==45 and not use_a56_facade());var f:=FileAccess.open(out_a30.path_join("visual.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native":true,"samples":records69,"forage":patch_proof,"physical_android":false,"facade":"A55 original unchanged"},"\t"));f.close();print("A69_FORAGE_AA_NATIVE_PASS ",patch_proof);get_tree().quit()
