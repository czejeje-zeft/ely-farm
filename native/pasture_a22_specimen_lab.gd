extends Node3D
var cam:Camera3D
var out:String
var metrics:Dictionary={}
var base:MeshInstance3D
func _ready()->void:
 out=ProjectSettings.globalize_path("res://../qa/quality/M1/pasture-a22/specimens");DirAccess.make_dir_recursive_absolute(out);get_viewport().msaa_3d=Viewport.MSAA_4X
 var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("#a4aaa3");var sky:=Sky.new();var pm:=PanoramaSkyMaterial.new();pm.panorama=load("res://assets/generated/lighting/overcast_soil.hdr");pm.energy_multiplier=.8;sky.sky_material=pm;env.sky=sky;env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#d7e1d7");env.ambient_light_energy=.48;env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 var w:=WorldEnvironment.new();w.environment=env;add_child(w)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-53,-35,0);sun.light_energy=.35;sun.light_color=Color("#f2f2e5");sun.shadow_enabled=true;sun.directional_shadow_max_distance=7;sun.light_angular_distance=1.5;add_child(sun)
 base=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(6,6);base.mesh=plane;base.position.y=-.006;var mat:=StandardMaterial3D.new();mat.albedo_color=Color("#746e5f");mat.roughness=.9;base.material_override=mat;add_child(base)
 cam=Camera3D.new();cam.fov=42;cam.near=.001;cam.far=18;add_child(cam);cam.make_current();call_deferred("review")
func grab(n:String,pos:Vector3,target:Vector3)->void:
 cam.position=pos;cam.look_at(target)
 for j in range(10):await RenderingServer.frame_post_draw
 var im:=get_viewport().get_texture().get_image();assert(im.save_png(out.path_join(n+".png"))==OK)
func review()->void:
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/generated/pasture-a22/manifest.json"))
 var refresh:bool="--pasture-grass01" in OS.get_cmdline_user_args()
 if refresh and FileAccess.file_exists(out.path_join("metrics.json")):metrics=JSON.parse_string(FileAccess.get_file_as_string(out.path_join("metrics.json")))
 for item in manifest.files:
  if not str(item.file).ends_with(".glb"):continue
  if refresh and not str(item.file).begins_with("grass01-"):continue
  var scene:=load("res://assets/generated/pasture-a22/"+str(item.file)) as PackedScene;var model:=scene.instantiate() as Node3D;add_child(model)
  var bb:=AABB();var first:=true
  for o in model.find_children("*","MeshInstance3D",true,false):
   var a:AABB=o.global_transform*o.get_aabb();bb=a if first else bb.merge(a);first=false
   for i in range(o.mesh.get_surface_count()):
    var mat:=o.mesh.surface_get_material(i) as StandardMaterial3D
    if mat:
     mat.cull_mode=BaseMaterial3D.CULL_DISABLED;mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC;mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR;mat.alpha_scissor_threshold=.38;mat.alpha_antialiasing_mode=BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE;mat.alpha_antialiasing_edge=.20
  assert(not first and bb.size.y>.01)
  model.position-=Vector3(bb.get_center().x,bb.position.y,bb.get_center().z);var ext:float=maxf(bb.size.x,maxf(bb.size.y,bb.size.z));var name:String=item.file.get_basename()
  await grab(name+"-quarter",Vector3(ext*1.25,ext*.88,ext*1.35),Vector3(0,bb.size.y*.46,0))
  await grab(name+"-macro",Vector3(ext*.68,ext*.55,ext*.80),Vector3(0,bb.size.y*.55,0))
  metrics[name]={"triangles":item.triangles,"components":item.components,"kept":item.kept_components,"bounds_m":[bb.size.x,bb.size.y,bb.size.z]};model.queue_free();await get_tree().process_frame
  print("A22_TUFT ",name," bounds=",bb.size)
 for name in ([] if refresh else ["Grass001","Grass004","grass_ground","grass_path_2"]):
  var p:String="res://assets/generated/pasture-a22/"+str(name)+"-";var ambient:bool=name.begins_with("Grass")
  var tex:=load(p+"displacement.jpg") as Texture2D;var image:=tex.get_image()
  if image.is_compressed():image.decompress()
  var mat:=StandardMaterial3D.new();mat.albedo_texture=load(p+("color.jpg" if ambient else "diffuse.jpg"));mat.normal_enabled=true;mat.normal_texture=load(p+("normalgl.jpg" if ambient else "nor_gl.jpg"));mat.normal_scale=.72;mat.roughness_texture=load(p+("roughness.jpg" if ambient else "rough.jpg"));mat.roughness=.95;mat.ao_enabled=true;mat.ao_texture=load(p+("ambientocclusion.jpg" if ambient else "ao.jpg"));mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
  var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(mat);var n:=96;var lo:=INF;var hi:=-INF;var verts:Array[Vector3]=[]
  for y in range(n+1):
   for x in range(n+1):
    var u:=Vector2(float(x)/n,float(y)/n);var px:int=mini(image.get_width()-1,int(u.x*image.get_width()));var py:int=mini(image.get_height()-1,int(u.y*image.get_height()));var h:float=image.get_pixel(px,py).r*.045;lo=minf(lo,h);hi=maxf(hi,h);verts.append(Vector3((u.x-.5)*1.4,h,(u.y-.5)*1.4))
  for y in range(n):
   for x in range(n):
    var a:=y*(n+1)+x
    for index in [a,a+1,a+n+2,a,a+n+2,a+n+1]:
     st.set_uv(Vector2(float(index%(n+1))/n,float(index/(n+1))/n));st.add_vertex(verts[index])
  st.index();st.generate_normals();st.generate_tangents();var patch:=MeshInstance3D.new();patch.mesh=st.commit();add_child(patch)
  await grab(name+"-surface",Vector3(1.08,1.18,1.19),Vector3.ZERO)
  await grab(name+"-grazing",Vector3(.59,.13,.66),Vector3(0,.035,0))
  metrics[name]={"actual_displaced_height_range_m":[lo,hi],"triangles":2*n*n,"actual_PBR":true,"assumed_width_m":1.4};patch.queue_free();await get_tree().process_frame
 var f:=FileAccess.open(out.path_join("metrics.json"),FileAccess.WRITE);f.store_string(JSON.stringify(metrics,"\t"));f.close();print("PASTURE_A22_INDIVIDUAL_OK ",metrics.size());get_tree().quit()
