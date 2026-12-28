extends Node3D
# Surrounding visual forest outside the exact 10ha boundary. Separate actual
# licensed native tree-card renders, not a baked photograph of a fake horizon.
# No collision claimed for distant backdrop. Road and river remain clear.
var count:int=0
func build()->void:
 var rng:=RandomNumberGenerator.new();rng.seed=540751;var boxes=[Rect2(-68.,-40.,40.,330.),Rect2(-26.,-65.,475.,40.),Rect2(-25.,277.,475.,43.),Rect2(472.,-42.,55.,334.)]
 var groups:Dictionary={}
 for k in range(boxes.size()):
  var r:Rect2=boxes[k];var cols:=ceili(r.size.x/9.);var rows:=ceili(r.size.y/9.)
  for i in range(cols):
   for j in range(rows):
    var p:=r.position+Vector2((i+.5)*r.size.x/cols,(j+.5)*r.size.y/rows)+Vector2(rng.randf_range(-3.6,3.6),rng.randf_range(-3.6,3.6));if rng.randf()<.14:continue
    var h:=rng.randf_range(9.5,20.5);var species:=1 if rng.randf()<.64 else 2;var variant:=rng.randi_range(0,3);var key:="%d:%d:%d"%[k,species,variant];if not groups.has(key):groups[key]=[]
    groups[key].append({"at":Vector3(p.x-200.,h*.49-.09,p.y-125.),"size":Vector3(h*rng.randf_range(.82,1.20),h,1.),"tone":rng.randf_range(.76,1.08)});count+=1
 for key in groups:
  var split:PackedStringArray=str(key).split(":");var file:String="island_tree_0"+split[1]+"-card-"+split[2]+".png";var mat:=StandardMaterial3D.new();mat.albedo_texture=load("res://assets/generated/tree-a26/"+file);mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR;mat.alpha_scissor_threshold=.32;mat.alpha_antialiasing_mode=BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE;mat.alpha_antialiasing_edge=.12;mat.billboard_mode=BaseMaterial3D.BILLBOARD_FIXED_Y;mat.billboard_keep_scale=true;mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mat.vertex_color_use_as_albedo=true;mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC;mat.cull_mode=BaseMaterial3D.CULL_DISABLED
  var quad:=QuadMesh.new();quad.material=mat;quad.size=Vector2.ONE;var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_colors=true;mm.mesh=quad;mm.instance_count=groups[key].size();for i in range(mm.instance_count):
   var e:Dictionary=groups[key][i];mm.set_instance_transform(i,Transform3D(Basis.from_scale(e.size),e.at));mm.set_instance_color(i,Color(e.tone*.96,e.tone,e.tone*.94))
  var m:=MultiMeshInstance3D.new();m.multimesh=mm;m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(m)
 print("A54_FOREST_BELT ",count," native source impostors ",groups.size()," batches")
