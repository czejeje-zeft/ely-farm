extends Node3D
class_name MicroReliefLabA59
const BASE="res://assets/generated/ground-a58/"
var camera:Camera3D
var proof:Array=[]
var patches:Array[MeshInstance3D]=[]
var clay:StandardMaterial3D
func _ready()->void:
 var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("#acbec7");env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#e1e8eb");env.ambient_light_energy=.22;var e:=WorldEnvironment.new();e.environment=env;add_child(e);var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-24.,-55.,0.);sun.light_energy=.9;sun.shadow_enabled=true;sun.directional_shadow_max_distance=5.;add_child(sun);camera=Camera3D.new();camera.current=true;camera.fov=54.;add_child(camera);clay=StandardMaterial3D.new();clay.albedo_color=Color("#a9a9a6");clay.roughness=.92;call_deferred("run")
func sample(im:Image,x:float,z:float,meters:float)->float:
 var u:float=fposmod(x/meters,1.)*im.get_width();var v:float=fposmod(z/meters,1.)*im.get_height();return im.get_pixel(mini(int(u),im.get_width()-1),mini(int(v),im.get_height()-1)).r
func geo(slug:String,meters:float,spacing:float)->ArrayMesh:
 var image:Image=(load(BASE+slug+"/displacement.jpg") as Texture2D).get_image();if image.is_compressed():image.decompress()
 var size:float=1.8;var n:=ceili(size/spacing);var step:float=size/n;var amp:float=.045 if slug=="gravel_road" else .035;var count:=(n+1)*(n+1);var vertices:=PackedVector3Array();vertices.resize(count);var normals:=PackedVector3Array();normals.resize(count);var uv:=PackedVector2Array();uv.resize(count);var tangents:=PackedFloat32Array();tangents.resize(count*4);var idx:=PackedInt32Array();idx.resize(n*n*6);var lo:=1.;var hi:=-1.
 for z in range(n+1):
  for x in range(n+1):
   var a:=z*(n+1)+x;var xx:float=x*step-size*.5;var zz:float=z*step-size*.5;var h:float=(sample(image,xx,zz,meters)-.5)*amp;var dx:float=(sample(image,xx+step,zz,meters)-sample(image,xx-step,zz,meters))*amp/(2.*step);var dz:float=(sample(image,xx,zz+step,meters)-sample(image,xx,zz-step,meters))*amp/(2.*step);vertices[a]=Vector3(xx,h,zz);normals[a]=Vector3(-dx,1.,-dz).normalized();uv[a]=Vector2(xx,zz)/meters;var t:=Vector3(1.,dx,0.).normalized();tangents[4*a]=t.x;tangents[4*a+1]=t.y;tangents[4*a+2]=t.z;tangents[4*a+3]=-1.;lo=minf(lo,h);hi=maxf(hi,h)
 var k:int=0;for z in range(n):
  for x in range(n):
   var a:=z*(n+1)+x;var b:=a+1;var c:=a+n+1;var d:=c+1;for j in [a,b,c,b,d,c]:idx[k]=j;k+=1
 var arr:Array=[];arr.resize(Mesh.ARRAY_MAX);arr[Mesh.ARRAY_VERTEX]=vertices;arr[Mesh.ARRAY_NORMAL]=normals;arr[Mesh.ARRAY_TEX_UV]=uv;arr[Mesh.ARRAY_TANGENT]=tangents;arr[Mesh.ARRAY_INDEX]=idx;var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr);proof.append({"source":slug,"spacing_m":spacing,"triangles":n*n*2,"relief_m":hi-lo});return mesh
func surface(slug:String)->StandardMaterial3D:
 var m:=StandardMaterial3D.new();m.albedo_texture=load(BASE+slug+"/diffuse.jpg");m.normal_enabled=true;m.normal_texture=load(BASE+slug+"/normal.jpg");m.normal_scale=.55;m.roughness_texture=load(BASE+slug+"/roughness.jpg");m.ao_enabled=true;m.ao_texture=load(BASE+slug+"/ao.jpg");m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC;return m
func shot(name:String,center:Vector3,path:String)->void:
 camera.position=center+Vector3(.12,.37,.85);camera.look_at(center+Vector3(0,0,-.15),Vector3.UP);for i in range(35):await RenderingServer.frame_post_draw
 assert(get_viewport().get_texture().get_image().save_png(path.path_join(name+".png"))==OK)
func run()->void:
 assert(DisplayServer.get_name()!="headless");var out:=ProjectSettings.globalize_path("res://../qa/quality/M1/micro-a59/"+RenderingServer.get_current_rendering_method());DirAccess.make_dir_recursive_absolute(out)
 for slug in ["grass_path_3","gravel_road"]:
  var meters:float=1. if slug=="grass_path_3" else 2.;var m:=surface(slug);var low:=MeshInstance3D.new();low.mesh=geo(slug,meters,.19);low.position=Vector3(-1.1,0,0);add_child(low);var hi:=MeshInstance3D.new();hi.mesh=geo(slug,meters,.015);hi.position=Vector3(1.1,0,0);add_child(hi)
  # No texture at all in clay proof: only actual geometry and raking light.
  low.material_override=clay;hi.material_override=clay;await shot(slug+"-coarse-clay",low.position,out);await shot(slug+"-fine-clay",hi.position,out);low.material_override=m;hi.material_override=m;await shot(slug+"-coarse-pbr",low.position,out);await shot(slug+"-fine-pbr",hi.position,out);low.queue_free();hi.queue_free();await get_tree().process_frame
 var f:=FileAccess.open(out.path_join("metrics.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native":true,"renders":8,"mesh_proof":proof,"clay_no_texture":true},"\t"));f.close();print("A59_MICRO_LAB_PASS 8 ",proof);get_tree().quit()
