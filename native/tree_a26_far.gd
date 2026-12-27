extends Node3D
class_name TreeFarA26
# One actual direction-specific native card facing the camera around the
# vertical axis. Crossed cards from the earlier scene looked like paper sheets.
var species:String
var height:float
var card:MeshInstance3D
var quad:QuadMesh
var material:StandardMaterial3D
var images:Array[Texture2D]=[]
var current_view:int=-1
var source_angle:float=0.
var card_size:float=0.
func build(id:String,h:float,offset:Vector3=Vector3.ZERO)->void:
 species=id;height=h
 var metadata:Dictionary={}
 if id.begins_with("island_"):metadata=JSON.parse_string(FileAccess.get_file_as_string("res://assets/generated/tree-a26/card-metrics.json"))
 for i in range(4):
  var file:=id+"-card-%d.png"%i;var path:String="res://assets/generated/tree-a26/"+file if id.begins_with("island_") else "res://assets/generated/pasture-a22/"+file if id=="jacaranda" else "res://assets/generated/tree-candidates/"+file
  var tex:=load(path) as Texture2D;assert(tex!=null);images.append(tex)
  if id.begins_with("island_"):card_size=h*float(metadata[file].ortho_size_m)/float(metadata[file].source_height_m)
  elif id=="jacaranda":card_size=h*28.1130109/19.4945068
 quad=QuadMesh.new();quad.size=Vector2.ONE*card_size if id!="broadleaf" else Vector2(h,h)
 card=MeshInstance3D.new();card.mesh=quad;card.position=Vector3(offset.x,h*.5,offset.z);material=StandardMaterial3D.new();material.albedo_color=Color("#b7c2b0");material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR;material.alpha_scissor_threshold=.34;material.alpha_antialiasing_mode=BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE;material.alpha_antialiasing_edge=.20;material.cull_mode=BaseMaterial3D.CULL_DISABLED;material.roughness=.96;material.billboard_mode=BaseMaterial3D.BILLBOARD_FIXED_Y;material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 card.material_override=material;card.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(card);set_view(0)
func set_view(i:int)->void:
 current_view=posmod(i,4);source_angle=PI*.5*current_view;var tex:Texture2D=images[current_view];material.albedo_texture=tex
 if species=="broadleaf":quad.size=Vector2(height*float(tex.get_width())/float(tex.get_height()),height)
func update_direction(world_position:Vector3)->void:
 var local:=to_local(world_position);var angle:float=fposmod(atan2(local.x,local.z),TAU)
 # Keep direction stable around the nearest-card boundary.
 if absf(wrapf(angle-source_angle,-PI,PI))>PI*.25+.075:set_view(roundi(angle/(PI*.5)))
func _process(_dt:float)->void:
 if material==null or not is_visible_in_tree():return
 var c:=get_viewport().get_camera_3d()
 if c:update_direction(c.global_position)
func set_daylight(t:float)->void:
 material.albedo_color=Color("#26313d").lerp(Color("#b7c2b0"),clampf(t,0.,1.))
