extends "res://menu_a86.gd"
const Mobile84=preload("res://mobile_hud_a84r2.gd")
var safe84:Mobile84
func settings_path()->String:return "user://elyfarm-a84-a86-ui-qa-settings.json" if "--a84-a86-ui-qa" in OS.get_cmdline_user_args() else "user://elyfarm-a84-a86-candidate-settings.json"
func _ready()->void:
 super._ready()
 continue_game.disabled=GameState.read_json("user://elyfarm-a84-a86-candidate-save.json").get("version",0)!=2
 if OS.has_feature("mobile") or "--a84-a86-ui-qa" in OS.get_cmdline_user_args():
  safe84=Mobile84.new();safe84.name="SafeMenu_A84";add_child(safe84);safe84.install_menu(self,"--a84-a86-ui-qa" in OS.get_cmdline_user_args())
  for node in settings.find_children("*","CheckButton",true,false):node.text="Adaptive resolution (Eco/Balanced)"
  for node in settings.find_children("*","HSlider",true,false):
   node.custom_minimum_size.y=44
   var lbl:=Label.new();lbl.text="Look sensitivity";lbl.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT;settings.add_child(lbl);settings.move_child(lbl,node.get_index())
  for node in settings.find_children("*","OptionButton",true,false):
   var pop:=node.get_popup() as PopupMenu;pop.add_theme_font_size_override("font_size",20);pop.add_theme_constant_override("v_separation",28)
func start(resume:bool)->void:
 GameState.resume_requested=resume;get_tree().change_scene_to_file("res://estate_a84_a86_candidate.tscn")
# Existing Credits dialog adds controls dynamically; apply same style to its Back.
func make_button(p:Control,t:String,fn:Callable)->Button:
 var b:Button=super.make_button(p,t,fn)
 if is_instance_valid(safe84):safe84.style_button(b,410.,62.,20)
 return b
