extends "res://play_a27.gd"
# A28 only: qualified source human and calibrated walk cadence. A27 stays available.
func candidate_id()->String:
 return "a28"
func player_source()->String:
 return "res://assets/generated/human-a28/farmer-a28-"+("detail" if high else "eco")+".glb"
func configure_motion()->void:
 # Source stance-contact estimate is 0.90 m/s; playback scales to real planar speed.
 player.walk_motion_reference=.90;player.max_walk_animation_rate=1.72
 if not high:
  mobile_profile=true;get_viewport().scaling_3d_mode=Viewport.SCALING_3D_MODE_BILINEAR;get_viewport().scaling_3d_scale=.80
  for n in get_children():
   if n is DirectionalLight3D:n.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS;n.directional_shadow_max_distance=22.
 player.human_animator.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
 for n in player.human_model.find_children("*","MeshInstance3D",true,false):
  var mesh:=n as MeshInstance3D
  for i in range(mesh.mesh.get_surface_count()):
   var m:=mesh.mesh.surface_get_material(i) as StandardMaterial3D
   if not m:continue
   m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
   if "Human skin" in m.resource_name:
    m.roughness=.55;m.metallic_specular=.24
    if RenderingServer.get_current_rendering_method()=="forward_plus":m.subsurf_scatter_enabled=true;m.subsurf_scatter_skin_mode=true;m.subsurf_scatter_strength=.22
   elif "hair" in m.resource_name.to_lower() or "eyelash" in m.resource_name.to_lower() or "eyebrow" in m.resource_name.to_lower():m.alpha_antialiasing_mode=BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE;m.alpha_antialiasing_edge=.25
