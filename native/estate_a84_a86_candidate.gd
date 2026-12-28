extends "res://estate_a86.gd"
## Isolated A84 mobile UI candidate on the accepted A86 world/grip. No scene or
## player changes besides inserting UI helper and optional Android touch router.
const Mobile84=preload("res://mobile_hud_a84r2.gd")
const Touch84=preload("res://mobile_touch_router_a84.gd")
var mobile84:Mobile84
var router84:Touch84
var mobile_qa84:bool=false
const CANDIDATE_SAVE="user://elyfarm-a84-a86-candidate-save.json"
const CANDIDATE_SETTINGS="user://elyfarm-a84-a86-candidate-settings.json"
const UI_QA_SETTINGS="user://elyfarm-a84-a86-ui-qa-settings.json"
func use_mobile_hud()->bool:return OS.has_feature("mobile") or "--a84-a86-ui-qa" in OS.get_cmdline_user_args()
func settings_path()->String:return UI_QA_SETTINGS if "--a84-a86-ui-qa" in OS.get_cmdline_user_args() else CANDIDATE_SETTINGS
func a33_path()->String:return "user://elyfarm-a84-a86-ui-qa-save.json" if "--a84-a86-ui-qa" in OS.get_cmdline_user_args() else CANDIDATE_SAVE
func _ready()->void:
 mobile_qa84="--a84-a86-ui-qa" in OS.get_cmdline_user_args()
 await super._ready()
 if use_mobile_hud():
  mobile84=Mobile84.new();mobile84.name="ResponsiveHUD_A84";add_child(mobile84)
  mobile84.install_world(overlay_root,player,run_button,interaction_button,inventory_label,pause_ui,map_ui,mobile_qa84)
  if OS.has_feature("android"):install_touch84(false)
  for l in overlay_root.find_children("*","Label",true,false):
   if l.text.begins_with("ELY FARM"):l.text="ELY FARM | A86 MOBILE UI"
func install_touch84(qa:bool=false)->void:
 if is_instance_valid(router84):return
 assert(mobile84 and (OS.has_feature("android") or mobile_qa84))
 router84=Touch84.new();router84.name="NativeTouchRouter_A84";add_child(router84);router84.configure(player,mobile84.touch_buttons,qa)
func save_and_menu()->void:
 if write_a30_save():save_quality78();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_a84_a86_candidate.tscn")
