extends "res://estate_a37.gd"
var river_mirror:PlanarReflectionA29
var high_feature_a39:bool=false
var sss_count:int=0
var relief_count:int=0
var preview_records:Array=[]
func create_climate_director()->ClimateDirector:
 var c:=ClimateDirectorA39.new();c.home=home;return c
func a33_path()->String:return "user://elyfarm-a39-lookdev-save.json"
func _ready()->void:
 high_feature_a39="--a39-visual-qa" in OS.get_cmdline_user_args()
 await super._ready()
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M2/cinematic-a39/"+RenderingServer.get_current_rendering_method());DirAccess.make_dir_recursive_absolute(out_a30)
 for l in overlay_root.find_children("*","Label",true,false):
  if l.text.begins_with("ELY FARM"):l.text="ELY FARM | CINEMATIC A39"
 if not high_feature_a39:return
 assert(RenderingServer.get_current_rendering_method()=="forward_plus","explicit native Forward+ required")
 apply_relief()
 apply_leaf_sss()
 var cam:=get_viewport().get_camera_3d()
 river_mirror=PlanarReflectionA29.new();add_child(river_mirror);river_mirror.setup(cam,-.42,Vector2i(480,216));river_mirror.interval=.24;river_mirror.max_far=145.;river_mirror.active=false
 var h:=geometry.hydrography as EstateHydrography;var river:ShaderMaterial=h.water_materials[-1]
 river.set_shader_parameter("planar",river_mirror.texture());river.set_shader_parameter("has_planar",true)
 call_deferred("cinematic_route")
func apply_relief()->void:
 var m:=home.ground_wet;var old:Dictionary={}
 for k in ["lawn_color","lawn_normal","grass_color","grass_normal","soil_color","soil_normal","beds","water_depressions","estate_origin_world","surface_wetness"]:old[k]=m.get_shader_parameter(k)
 m.shader=load("res://courtyard_a39_ground.gdshader");for k in old:m.set_shader_parameter(k,old[k])
 m.set_shader_parameter("relief_height",load("res://assets/generated/courtyard-ground/Grass005/displacement.jpg"))
 for n in home.garden.find_children("*","MeshInstance3D",true,false):
  if n.material_override==m and n.mesh is PlaneMesh:
   (n.mesh as PlaneMesh).subdivide_width=145;(n.mesh as PlaneMesh).subdivide_depth=145;relief_count+=1
 assert(relief_count==1)
func apply_leaf_sss()->void:
 var seen:Dictionary={}
 for gh in bays:
  for n in gh.crops.find_children("*","MultiMeshInstance3D",true,false):
   var mesh:Mesh=n.multimesh.mesh
   for i in range(mesh.get_surface_count()):
    var m:=mesh.surface_get_material(i) as StandardMaterial3D
    if m==null or seen.has(m) or m.transparency!=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:continue
    m.subsurf_scatter_enabled=true;m.subsurf_scatter_strength=.28
    seen[m]=true;sss_count+=1
 assert(sss_count>0)
func _process(dt:float)->void:
 super._process(dt)
 if river_mirror:
  var cam:=get_viewport().get_camera_3d()
  if cam:
   river_mirror.source_camera=cam
   var x:float=cam.global_position.x+200.
   river_mirror.active=x>405. and x<460.
func cinematic_view(plan:Vector2,target:Vector3,minute:float,label:String)->void:
 player.position=geometry.v(plan.x,plan.y,.08);player.velocity=Vector3.ZERO;player.set_pov(false);climate.absolute_minute=minute;climate_director.apply_sample()
 for i in range(12):await get_tree().physics_frame
 grass.rebuild();geometry.foliage.update_near(true);await aim_a30(target)
 await shot_a30(label)
 if not evidence_a30.is_empty():evidence_a30[-1]["mirror_updates"]=river_mirror.updates
func cinematic_route()->void:
 # Native high-renderer isolated comparison. This is not an Eco FPS or
 # gameplay traversal benchmark; sample actual frames at repeatable sites.
 await cinematic_view(Vector2(125.35,44.2),geometry.v(125.35,34.5,1.65),601.,"01-home-lighting")
 await cinematic_view(Vector2(75.,99.23),geometry.v(75.,81.,1.2),606.,"02-greenhouse-sss")
 await cinematic_view(Vector2(418.,122.),geometry.v(437.,122.,.4),746.,"03-actual-river-planar")
 await cinematic_view(Vector2(424.3,111.5),geometry.v(437.,116.,0.),746.,"04-river-close")
 assert(river_mirror.updates>2)
 var env:=geometry.world_environment
 assert(env.volumetric_fog_enabled and env.ssao_enabled and env.ssil_enabled and env.glow_enabled and geometry.sun.light_angular_distance>0.)
 var report={"renderer":RenderingServer.get_current_rendering_method(),"rendered":DisplayServer.get_name()!="headless","native_volumetric":env.volumetric_fog_enabled,"native_ssao":env.ssao_enabled,"native_ssil":env.ssil_enabled,"native_glow":env.glow_enabled,"soft_light_angular_distance":geometry.sun.light_angular_distance,"sss_material_count":sss_count,"source_displacement_meshes":relief_count,"actual_reflection_updates":river_mirror.updates,"renders":evidence_a30,"qualification":"Forward+ desktop cinematic comparison only; not Eco or Android performance"}
 var f:=FileAccess.open(out_a30.path_join("metrics.json"),FileAccess.WRITE);f.store_string(JSON.stringify(report,"\t"));f.close();print("A39_CINEMATIC_OK ",report);get_tree().quit()
