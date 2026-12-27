extends "res://estate_a30.gd"
# A31 visual correction lab is a separate native scene, no overwriting A30.
var audit_a31:bool=false
var appearance_timer:float=.5
func create_grass()->EstateGrass:
 return EstateGrassA31.new()
func create_geometry()->EstateGeometry:
 return EstateGeometryA31.new()
func _ready()->void:
 audit_a31="--a31-visual-qa" in OS.get_cmdline_user_args()
 await super._ready()
 save_path="user://elyfarm-a31-qa-save.json" if audit_a31 else "user://elyfarm-a31-save.json"
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M2/landscape-a31/"+("headless" if DisplayServer.get_name()=="headless" else "wide"));DirAccess.make_dir_recursive_absolute(out_a30)
 for l in overlay_root.find_children("*","Label",true,false):
  if l.text.begins_with("ELY FARM"):l.text="ELY FARM | LANDSCAPE A31"
 if audit_a31:call_deferred("visual_a31")
func _process(dt:float)->void:
 super._process(dt)
 appearance_timer+=dt
 if appearance_timer>=.25 and is_instance_valid(climate) and is_instance_valid(geometry):
  appearance_timer=0.;(geometry as EstateGeometryA31).update_weather_appearance(climate.sample())
func preview(plan:Vector2,target:Vector3,minute:float,label:String)->void:
 # Matched camera positions for visual comparison; not presented as
 # physical traversal. A30 already has distinct native input evidence.
 player.position=geometry.v(plan.x,plan.y,.08);player.velocity=Vector3.ZERO;player.set_pov(false)
 climate.absolute_minute=minute;climate_director.apply_sample()
 for i in range(12):await get_tree().physics_frame
 grass.rebuild();geometry.foliage.update_near(true);await aim_a30(target)
 await shot_a30(label)
 if not evidence_a30.is_empty():evidence_a30[-1]["bank_blade_tiles"]=(grass as EstateGrassA31).bank_blade_tiles
func visual_a31()->void:
 var g:=geometry as EstateGeometryA31
 assert(g.card_shaders.size()==2 and g.road_materials.size()==4)
 var changed:int=0
 for c in g.foliage.cards:
  if c.material_override is ShaderMaterial:changed+=1
 assert(changed==g.foliage.cards.size())
 await preview(Vector2(418,122),g.v(437.,122.,.4),746.,"01-river-matched")
 await preview(Vector2(419.2,110),g.v(419.1,144.,.6),660.,"02-road-along")
 await preview(Vector2(403,122),g.v(437,122,.4),741.,"03-gate-matched")
 await preview(Vector2(424.3,111.5),g.v(424.7,114.5,.03),661.,"05-roadside-blades-near")
 await preview(Vector2(125.35,44.2),g.v(125.35,34.5,1.65),601.,"04-homestead-matched")
 var rec={"bank_blade_tiles_at_last_view":(grass as EstateGrassA31).bank_blade_tiles,"rendered":DisplayServer.get_name()!="headless","status":"visual_candidate_not_qualified","card_batches":changed,"original_canopy_sites":g.foliage.billboard_count,"road_surfaces":g.road_materials.size(),"renders":evidence_a30,"method":"matched actual native camera positions, not traversal"}
 var f:=FileAccess.open(out_a30.path_join("visual.json"),FileAccess.WRITE);f.store_string(JSON.stringify(rec,"\t"));f.close()
 print("A31_VISUAL_ROUTE_OK ",rec);get_tree().quit()
