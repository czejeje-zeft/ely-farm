extends "res://estate_a78.gd"
const Player86=preload("res://estate_player_a79.gd")
const Trees86=preload("res://estate_vegetation_a83_baked.gd")
var qa86:bool=false
var resume86:bool=false
var grip86:bool=false
var grip_records86:Array=[]
var trees86:Node3D
func qa_label60()->String:return "A86"
func a33_path()->String:
 if grip86:return "user://elyfarm-a86-grip-qa-save.json"
 return "user://elyfarm-a86-qa-save.json" if qa86 or resume86 else "user://elyfarm-a86-save.json"
func settings_path()->String:
 return "user://elyfarm-a86-qa-settings.json" if qa86 or resume86 or grip86 else "user://elyfarm-a86-settings.json"
func create_player()->EstatePlayer:return Player86.new()
# A83 installs immediately after inherited startup. Do not reserve legacy near geometry first.
func defer_legacy_canopy_near()->bool:return DisplayServer.get_name()!="headless" and "--lazy-legacy-foliage" in OS.get_cmdline_user_args()
func _ready()->void:
 qa86="--a86-ground-qa" in OS.get_cmdline_user_args();resume86="--a86-resume-qa" in OS.get_cmdline_user_args();grip86="--a86-grip-qa" in OS.get_cmdline_user_args();await super._ready()
 trees86=Trees86.new();trees86.name="BakedSourceCanopyA83";geometry.add_child(trees86);trees86.install(geometry.foliage);trees86.climate(climate.sample())
 if DisplayServer.get_name()!="headless":
  var treeproof:Dictionary=trees86.proof();assert(treeproof.all_exact_tree_sites==geometry.foliage.billboard_count);print("A86_BAKED_TREE_PROOF ",treeproof)
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/play-a86/"+("headless" if DisplayServer.get_name()=="headless" else "compatibility"));DirAccess.make_dir_recursive_absolute(out_a30)
 for l in overlay_root.find_children("*","Label",true,false):
  if l.text.begins_with("ELY FARM"):l.text="ELY FARM | LIVING ESTATE A86"
 if qa86:call_deferred("route60")
 elif resume86:call_deferred("resume_route60")
 elif grip86:call_deferred("actual_grip86")
func record_grip86(tag:String)->void:
 await wait_ticks(30);var proof:Dictionary=player.call("grip_metrics");assert(proof.active and proof.blend>.95,"grip settled on the actual watering can")
 assert(proof.wrist_handle_attachment_error_m<.002 and proof.first_handle_attachment_error_m<.002 and proof.finger_target_error_deg<2.,"both POVs maintain source-fit grip")
 proof["tag"]=tag;grip_records86.append(proof);await shot_a30(tag)
func tap_pov86()->void:
 var e:=InputEventKey.new();e.physical_keycode=KEY_V;e.keycode=KEY_V;e.pressed=true;get_viewport().push_input(e,true);await wait_ticks(4);e=InputEventKey.new();e.physical_keycode=KEY_V;e.keycode=KEY_V;e.pressed=false;get_viewport().push_input(e,true);await wait_ticks(6)
func actual_grip86()->void:
 player.set_pov(false);await walk_a30(home_target(3.9,15.),"grip garden");await walk_a30(home_target(3.35,11.7),"grip ramp");await walk_a30(home_target(3.35,10.14),"grip deck");await walk_a30(home_target(2.5,11.4),"actual watering can bench")
 await aim_a30(home.tool_can.global_position+Vector3.UP*home.tool_can.bounds.size.y*.53);assert(player.focused_interactable==home.tool_can,"actual watering-can ray")
 await tap_a30("interact");await tap_a30("equip_toggle");assert(candidate_inventory.equipped=="watering-can");await record_grip86("01-water-can-first-person")
 await tap_pov86();assert(player.third_person);await record_grip86("02-water-can-third-person")
 await walk_a30(home_target(3.35,10.14),"carry along porch");await walk_a30(home_target(3.35,11.7),"carry down ramp");await walk_a30(home_target(3.9,15.),"carry along physical stone path");await record_grip86("03-carried-to-garden")
 await tap_pov86();assert(not player.third_person);await record_grip86("04-first-person-return")
 await tap_a30("drop_equipped");assert(candidate_inventory.equipped.is_empty(),"actual drop");await wait_ticks(12);assert(not player.call("grip_metrics").active)
 var f:=FileAccess.open(out_a30.path_join("actual-grip-route.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native":DisplayServer.get_name()!="headless","records":grip_records86,"actual_walk_m":travel_m,"pickup_equip_drop":true,"actual_view_key":true,"fixture_count":lights_a55.fixture_count,"facade":"A55 unchanged","water_can_only":true},"\t"));f.close()
 print("A86_ACTUAL_ESTATE_GRIP_PASS ",grip_records86.size()," walk ",travel_m);get_tree().quit()
func apply_a55_sample(s:Dictionary)->void:
 super.apply_a55_sample(s)
 if is_instance_valid(trees86):trees86.climate(s)
func save_and_menu()->void:
 if write_a30_save():save_quality78();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_a86.tscn")

