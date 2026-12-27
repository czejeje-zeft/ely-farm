extends TreeA25
class_name TreeA26
const NEW:String="res://assets/generated/tree-a26/"
var root_measure:Dictionary
var root_radius:float
var trunk_collision_radius:float
var original_root:Vector3
var canopy_offset:Vector3
func source_paths(id:String,quality:bool)->Dictionary:
 if id.begins_with("island_"):
  return {"reference":NEW+id+"-detail.glb","near":NEW+id+("-detail" if quality else "-eco")+".glb","mid":NEW+id+"-mid.glb","shadow":NEW+id+"-shadow.glb"}
 return {"reference":ORIGINAL_MID[id],"near":ORIGINAL_DETAIL[id] if quality else ORIGINAL_MID[id],"mid":BASE+id+"-mid-distance.glb","shadow":BASE+id+"-shadow.glb"}
func attach_root(path:String,anchor:Vector3,b:AABB,shade:bool)->Node3D:
 var pack:=load(path) as PackedScene;assert(pack!=null,"A26 model "+path);var n:=pack.instantiate() as Node3D;add_child(n)
 var s:float=height/b.size.y;n.scale=Vector3.ONE*s;n.position=-anchor*s;var tris:int=0
 for o in n.find_children("*","MeshInstance3D",true,false):
  o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if shade else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  for i in range(o.mesh.get_surface_count()):
   tris+=o.mesh.surface_get_array_index_len(i)/3
   var mat:=o.mesh.surface_get_material(i) as StandardMaterial3D
   if mat:
    mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    if mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
     mat.alpha_antialiasing_mode=BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE;mat.alpha_antialiasing_edge=.2;mat.backlight_enabled=true;mat.backlight=Color(.12,.20,.09)
 n.set_meta("triangles",tris);return n
func build(id:String,h:float,quality:bool)->void:
 species=id;height=h;high=quality
 var paths:=source_paths(id,quality)
 root_measure=TreeA26Root.cached_measure(id) if not quality else {}
 if root_measure.is_empty():
  var ref:=load(paths.reference).instantiate() as Node3D;add_child(ref);root_measure=TreeA26Root.measure(ref,self);ref.free()
 rect=root_measure.bounds;original_root=root_measure.anchor;root_radius=float(root_measure.root_radius_p90_m)*height/rect.size.y;canopy_offset=(rect.get_center()-original_root)*height/rect.size.y
 near_model=attach_root(paths.near,original_root,rect,false);mid_model=attach_root(paths.mid,original_root,rect,false);shade_model=attach_root(paths.shadow,original_root,rect,true)
 tri_counts[0]=near_model.get_meta("triangles");tri_counts[1]=mid_model.get_meta("triangles");tri_counts[3]=shade_model.get_meta("triangles")
 far_model=Node3D.new();add_child(far_model)
 var billboard:=TreeFarA26.new();far_model.add_child(billboard);billboard.build(id,height,Vector3.ZERO if id.begins_with("island_") else canopy_offset);tri_counts[2]=2
 # Actual collision at the measured trunk anchor, not at the canopy centre. Approximate base radius source-derived.
 trunk_collision_radius=clampf(root_radius*.5,.20,.72)
 var b:=StaticBody3D.new();b.name="Measured trunk collision";add_child(b);var shape:=CylinderShape3D.new();shape.radius=trunk_collision_radius;shape.height=2.2;var c:=CollisionShape3D.new();c.shape=shape;c.position.y=1.10;b.add_child(c)
 update_state(10.,true)
func metrics()->Dictionary:
 var d:=super.metrics();d["source_root_anchor"]=[original_root.x,original_root.y,original_root.z];d["root_radius_p90_m"]=root_radius;d["trunk_collision_radius_m"]=trunk_collision_radius;d["canopy_offset_m"]=[canopy_offset.x,canopy_offset.y,canopy_offset.z];return d
