extends Node3D
class_name TreeA25
const BASE:String="res://assets/generated/tree-a25/"
const ORIGINAL_MID:Dictionary={"jacaranda":"res://assets/generated/pasture-a22/jacaranda-a22-lod1.glb","broadleaf":"res://assets/generated/tree-candidates/broadleaf-mid.glb"}
const ORIGINAL_DETAIL:Dictionary={"jacaranda":"res://assets/generated/pasture-a22/jacaranda-a22-lod0.glb","broadleaf":"res://assets/generated/tree-candidates/broadleaf-detail.glb"}
var near_model:Node3D
var mid_model:Node3D
var far_model:Node3D
var shade_model:Node3D
var species:String
var high:bool
var height:float
var state:int=-1
var shadow_active:bool=false
var transitions:int=0
var tri_counts:Array=[0,0,4,0]
var rect:AABB
func local_bounds(n:Node3D)->AABB:
 var first:=true;var result:=AABB()
 for child in n.find_children("*","MeshInstance3D",true,false):
  var mi:=child as MeshInstance3D;var bb:AABB=(global_transform.affine_inverse()*mi.global_transform)*mi.get_aabb();result=bb if first else result.merge(bb);first=false
 assert(not first);return result
func attach(path:String,original_bounds:AABB,shade:bool)->Node3D:
 var pack:=load(path) as PackedScene;assert(pack!=null,"A25 missing "+path);var n:=pack.instantiate() as Node3D;add_child(n)
 var s:float=height/original_bounds.size.y;n.scale=Vector3.ONE*s;n.position=-Vector3(original_bounds.get_center().x,original_bounds.position.y,original_bounds.get_center().z)*s
 var tris:int=0
 for o in n.find_children("*","MeshInstance3D",true,false):
  o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if shade else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  for i in range(o.mesh.get_surface_count()):
   tris+=o.mesh.surface_get_array_index_len(i)/3
   var mat:=o.mesh.surface_get_material(i) as StandardMaterial3D
   if mat:
    mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    if mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
     mat.alpha_antialiasing_mode=BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE;mat.alpha_antialiasing_edge=.20;mat.backlight_enabled=true;mat.backlight=Color(.13,.20,.09)
 n.set_meta("triangles",tris);return n
func build(id:String,h:float,quality:bool)->void:
 species=id;height=h;high=quality
 var reference:Node3D=load(ORIGINAL_MID[id]).instantiate();add_child(reference);rect=local_bounds(reference);reference.free()
 near_model=attach(ORIGINAL_DETAIL[id] if high else ORIGINAL_MID[id],rect,false);mid_model=attach(BASE+id+"-mid-distance.glb",rect,false);shade_model=attach(BASE+id+"-shadow.glb",rect,true)
 tri_counts[0]=near_model.get_meta("triangles");tri_counts[1]=mid_model.get_meta("triangles");tri_counts[3]=shade_model.get_meta("triangles")
 far_model=Node3D.new();add_child(far_model)
 for axis in range(2):
  var path:String="res://assets/generated/pasture-a22/jacaranda-card-%d.png"%axis if id=="jacaranda" else "res://assets/generated/tree-candidates/broadleaf-card-%d.png"%axis
  var tex:=load(path) as Texture2D;assert(tex!=null)
  var quad:=QuadMesh.new()
  # Actual source canopy crop aspect (rather than stretching the broadleaf card into a square).
  if id=="broadleaf":quad.size=Vector2(height*float(tex.get_width())/float(tex.get_height()),height)
  else:quad.size=Vector2.ONE*height*28.1130109/19.4945068
  var n:=MeshInstance3D.new();n.mesh=quad;n.position.y=height*.5;n.rotation.y=float(axis)*PI*.5;var mat:=StandardMaterial3D.new();mat.albedo_texture=tex;mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR;mat.alpha_scissor_threshold=.34;mat.alpha_antialiasing_mode=BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE;mat.alpha_antialiasing_edge=.2;mat.cull_mode=BaseMaterial3D.CULL_DISABLED;mat.roughness=.96;mat.albedo_color=Color("#bac4b3");mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC;n.material_override=mat;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;far_model.add_child(n)
 update_state(10.,true)
func update_state(distance_m:float,force:bool=false)->void:
 var near_limit:float=14. if high else 10.5
 var far_limit:float=24. if high else 19.0
 var target:int=0 if distance_m<near_limit else 1 if distance_m<far_limit else 2
 if not force and state>=0:
  if state==0 and distance_m<near_limit+1.2:target=0
  if state==1 and distance_m>near_limit-1.2 and distance_m<far_limit+1.3:target=1
  if state==2 and distance_m>far_limit-1.3:target=2
 if target!=state or force:
  state=target;near_model.visible=state==0;mid_model.visible=state==1;far_model.visible=state==2;transitions+=1
 var allow:bool=distance_m<24. if high else distance_m<18.
 shadow_active=allow;shade_model.visible=allow
func _process(_dt:float)->void:
 if near_model==null:return
 var cam:=get_viewport().get_camera_3d()
 if cam:update_state(cam.global_position.distance_to(global_position+Vector3.UP*height*.28))
func metrics()->Dictionary:
 return {"species":species,"height":height,"lod":state,"shadow_active":shadow_active,"visible_triangles":tri_counts[state],"shadow_triangles":tri_counts[3] if shadow_active else 0,"transitions":transitions,"reference_bounds_m":[rect.size.x,rect.size.y,rect.size.z],"near_visible":near_model.visible,"mid_visible":mid_model.visible,"far_visible":far_model.visible}
