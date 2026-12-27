extends "res://estate_a40.gd"
var old_grass:EstateGrassA40
var proof:Array=[]
func create_grass()->EstateGrass:return EstateGrassA43.new()
func a33_path()->String:return "user://elyfarm-a43-lookdev.json"
func _ready()->void:
 await super._ready()
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M1/grass-a43/wide");DirAccess.make_dir_recursive_absolute(out_a30)
 old_grass=EstateGrassA40.new();old_grass.player=player;old_grass.quality=GameState.quality;add_child(old_grass);old_grass.hide();old_grass.process_mode=Node.PROCESS_MODE_DISABLED
 for l in overlay_root.find_children("*","Label",true,false):
  if l.text.begins_with("ELY FARM"):l.text="ELY FARM | GRASS A43"
 call_deferred("matched_site_comparison")
func compare_site(site:String,plan:Vector2,target:Vector3)->void:
 lookdev_mode=true;climate.running=false
 player.position=geometry.v(plan.x,plan.y,.08);player.velocity=Vector3.ZERO;climate.absolute_minute=602.;climate_director.apply_sample();player.set_pov(false)
 await aim_a30(target);for i in range(10):await get_tree().physics_frame
 geometry.foliage.update_near(true)
 grass.hide();grass.process_mode=Node.PROCESS_MODE_DISABLED;old_grass.show();old_grass.rebuild();await shot_a30(site+"-before")
 old_grass.hide();grass.show();grass.process_mode=Node.PROCESS_MODE_INHERIT;grass.rebuild();await shot_a30(site+"-after")
 proof.append({"site":site,"new_tiles":(grass as EstateGrassA43).stats_a43(),"before":evidence_a30[-2],"after":evidence_a30[-1]})
func matched_site_comparison()->void:
 assert(DisplayServer.get_name()!="headless")
 await compare_site("01-meadow",Vector2(111.,55.),geometry.v(117.,63.,.30))
 await compare_site("02-river-verge",Vector2(424.2,113.),geometry.v(428.,117.,-.12))
 await compare_site("03-pasture-edge",Vector2(141.0,209.5),geometry.v(145.0,205.0,.35))
 var f:=FileAccess.open(out_a30.path_join("comparison.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"rendered":true,"matched_camera":true,"native_comparisons":proof,"physical_android":false},"	"));f.close();print("A43_GRASS_COMPARISON_OK ",proof);get_tree().quit()
