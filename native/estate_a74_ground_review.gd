extends "res://estate_a71.gd"
const Look=preload("res://ground_a74_materials.gd")
var a74_rows:Array=[]
var look:RefCounted
func a33_path()->String:return "user://elyfarm-a74-ground-review.json"
func _ready()->void:
 await super._ready()
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/ground-a74/compatibility");DirAccess.make_dir_recursive_absolute(out_a30)
 lookdev_mode=true;climate.running=false;climate_director.process_mode=Node.PROCESS_MODE_DISABLED;player.set_pov(false);get_viewport().scaling_3d_scale=.8;get_viewport().msaa_3d=Viewport.MSAA_DISABLED;Engine.max_fps=60
 call_deferred("run_a74")
func shot74(site:Dictionary,tag:String,minute:float)->void:
 set_time_a55(minute);await staged_view(site.at,site.target);lawn_a54.refresh(true);stream_a54.refresh(true);micro60.refresh(true);gm66.refresh(true);gravel66.refresh(true)
 var row:=await measure(site.id,tag);row["scale"]=get_viewport().scaling_3d_scale;row["msaa"]=get_viewport().msaa_3d;row["weather"]=climate.sample();row["daytime"]=minute;a74_rows.append(row)
 assert(is_equal_approx(row.scale,.8))
func run_a74()->void:
 assert(DisplayServer.get_name()!="headless")
 var sites=[{"id":"courtyard","at":Vector2(124.,44.),"target":geometry.v(130.,29.,1.3)},{"id":"path-close","at":Vector2(126.,43.),"target":geometry.v(125.5,40.5,.02)},{"id":"road-edge","at":Vector2(120.,123.),"target":geometry.v(128.,125.5,.2)}]
 for s in sites:await shot74(s,"baseline",1935.)
 look=Look.new()
 var proof:Dictionary=look.apply(ground57,micro60,gm66,stone60,lawn_a54,stream_a54)
 assert(proof.exact_physical_stones==19 and proof.leaf_materials_swapped>10 and proof.ground_materials_swapped>=5)
 for s in sites:await shot74(s,"candidate",1935.)
 look.restore()
 for s in sites:await shot74(s,"baseline-repeat",1935.)
 assert(not use_a56_facade() and lights_a55.fixture_count==45 and living.process_mode!=Node.PROCESS_MODE_DISABLED and fish_school.process_mode!=Node.PROCESS_MODE_DISABLED)
 var f:=FileAccess.open(out_a30.path_join("visual.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native":true,"actors_active":true,"fixed_scale":.8,"samples":a74_rows,"candidate":proof},"\t"));f.close()
 print("A74_FIXED_GROUND_PASS ",proof," ",a74_rows.size());get_tree().quit()
