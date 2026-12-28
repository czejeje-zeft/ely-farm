extends EstateDoor
# Real .9m solid sliding leaf, exact original interaction/save format. Wall
# cavity in candidate builder contains the translated panel. Flush pull avoids
# extending handle through the pocket wall skins.
func _ready()->void:
 wooden=StandardMaterial3D.new();wooden.albedo_color=Color("#705039");wooden.roughness=.70
 var tex:="res://assets/generated/door-lab/oak_diff.jpg"
 if ResourceLoader.exists(tex):wooden.albedo_texture=load(tex);wooden.albedo_color=Color(.55,.50,.43);wooden.normal_enabled=true;wooden.normal_texture=load("res://assets/generated/door-lab/oak_nor_gl.jpg");wooden.normal_scale=.30;wooden.uv1_triplanar=true;wooden.uv1_scale=Vector3(.8,.8,.8)
 frame_mat=StandardMaterial3D.new();frame_mat.albedo_color=Color("#504236");frame_mat.roughness=.76;metal=StandardMaterial3D.new();metal.albedo_color=Color("#525a5a");metal.metallic=.7;metal.roughness=.36
 panel=AnimatableBody3D.new();panel.position=Vector3(-WIDTH*.5,0,0);panel.collision_layer=1;panel.collision_mask=0;panel.sync_to_physics=false;panel.add_to_group("estate_interactable");add_child(panel)
 visual_box(panel,Vector3(WIDTH-.025,HEIGHT-.025,.036),Vector3(WIDTH*.5,HEIGHT*.5,0),wooden);collider(panel,Vector3(WIDTH-.025,HEIGHT-.025,.038),Vector3(WIDTH*.5,HEIGHT*.5,0))
 for side in [-1.,1.]:
  visual_box(panel,Vector3(.052,.16,.006),Vector3(.78,1.02,side*.020),metal)
  var dark:=StandardMaterial3D.new();dark.albedo_color=Color("#222b28");dark.roughness=.68;visual_box(panel,Vector3(.028,.116,.003),Vector3(.78,1.02,side*.023),dark)
 for side in [-1.,1.]:
  var jamb:=StaticBody3D.new();jamb.collision_layer=1;jamb.collision_mask=0;jamb.add_to_group("estate_interactable");add_child(jamb)
  var pos:=Vector3(side*(WIDTH*.5+.045),HEIGHT*.5,0);visual_box(jamb,Vector3(.09,HEIGHT+.09,.18),pos,frame_mat);collider(jamb,Vector3(.09,HEIGHT+.09,.18),pos)
 visual_box(self,Vector3(WIDTH+.18,.09,.18),Vector3(0,HEIGHT+.045,0),frame_mat);apply_angle()
func apply_angle()->void:
 panel.position.x=-WIDTH*.5-WIDTH*clampf(angle/MAX_SWING,0.,1.);panel.rotation.y=0.
func safe(actor_world:Vector3)->bool:
 var a:=to_local(actor_world);return not (absf(a.z)<.36 and a.x>-.78 and a.x<.78)
