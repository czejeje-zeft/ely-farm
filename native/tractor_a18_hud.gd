extends CanvasLayer
class_name TractorA18HUD
## Native responsive preview controls. TouchScreenButton supports simultaneous
## steering and throttle input; wide desktop proxy is separate from Android QA.
var vehicle:FarmTractorA18
var player:EstatePlayer
var root:Control
var status:Label
var prompt_label:Label
var action:Button
var ignition:Button
var pov:Button
var pause_panel:PanelContainer
var drive_buttons:Dictionary={}
var last_mounted:bool=false
func _ready()->void:
 process_mode=Node.PROCESS_MODE_ALWAYS;root=Control.new();add_child(root);root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);root.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var panel:=PanelContainer.new();root.add_child(panel);panel.position=Vector2(20,17);panel.custom_minimum_size=Vector2(280,105);var col:=VBoxContainer.new();panel.add_child(col);var title:=Label.new();title.text="ELY FARM / TRACTOR";col.add_child(title);status=Label.new();col.add_child(status)
 prompt_label=Label.new();root.add_child(prompt_label);prompt_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM);prompt_label.offset_left=-190;prompt_label.offset_right=190;prompt_label.offset_top=-152;prompt_label.offset_bottom=-110;prompt_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 action=anchored_button("ENTER / EXIT",-155,-86,-20,-24);action.pressed.connect(func():
  if vehicle.has_driver():vehicle.dismount()
  else:player.queue_interact())
 ignition=anchored_button("IGNITION",-300,-86,-165,-24);ignition.pressed.connect(vehicle.ignition)
 pov=Button.new();pov.text="POV";root.add_child(pov);pov.set_anchors_preset(Control.PRESET_TOP_RIGHT);pov.offset_left=-190;pov.offset_right=-90;pov.offset_top=17;pov.offset_bottom=80;pov.pressed.connect(func():
  if vehicle.has_driver():vehicle.set_view(not vehicle.third_person)
  else:player.set_pov(not player.third_person))
 var pause:=Button.new();pause.text="II";root.add_child(pause);pause.set_anchors_preset(Control.PRESET_TOP_RIGHT);pause.offset_left=-75;pause.offset_right=-20;pause.offset_top=17;pause.offset_bottom=80;pause.pressed.connect(toggle_pause)
 pause_panel=PanelContainer.new();root.add_child(pause_panel);pause_panel.set_anchors_preset(Control.PRESET_CENTER);pause_panel.offset_left=-155;pause_panel.offset_right=155;pause_panel.offset_top=-85;pause_panel.offset_bottom=85;var list:=VBoxContainer.new();pause_panel.add_child(list);var label:=Label.new();label.text="   TRACTOR CANDIDATE / PAUSED   ";list.add_child(label);var resume:=Button.new();resume.text="Resume";list.add_child(resume);resume.pressed.connect(toggle_pause);var save:=Button.new();save.text="Save parked tractor";list.add_child(save);save.pressed.connect(func():save.text="Saved" if vehicle.save_parked("user://tractor-a18-candidate.json") else "Stop before saving");var back:=Button.new();back.text="Return to title";list.add_child(back);back.pressed.connect(func():get_tree().paused=false;release_drive();get_tree().change_scene_to_file("res://menu.tscn"));pause_panel.hide()
 for spec in [["left","◀"],["right","▶"],["forward","▲"],["back","▼"]]:make_drive_button(spec[0],spec[1])
 player.interaction_focus_changed.connect(func(t):
  if not vehicle.has_driver():prompt_label.text=t)
 vehicle.state_changed.connect(update_state);get_viewport().size_changed.connect(layout_drive);layout_drive();update_state()
func anchored_button(text:String,left:float,top:float,right:float,bottom:float)->Button:
 var b:=Button.new();b.text=text;root.add_child(b);b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT);b.offset_left=left;b.offset_top=top;b.offset_right=right;b.offset_bottom=bottom;return b
func tex(color:Color)->ImageTexture:
 var im:=Image.create(88,78,false,Image.FORMAT_RGBA8);im.fill(color);return ImageTexture.create_from_image(im)
func make_drive_button(input:String,label:String)->void:
 var b:=TouchScreenButton.new();b.action=input;b.texture_normal=tex(Color(.15,.25,.20,.75));b.texture_pressed=tex(Color(.40,.55,.31,.94));var shape:=RectangleShape2D.new();shape.size=Vector2(88,78);b.shape=shape;b.shape_centered=true;b.passby_press=false;add_child(b)
 var l:=Label.new();l.text=label;l.position=Vector2(0,9);l.size=Vector2(88,60);l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;l.add_theme_font_size_override("font_size",36);l.mouse_filter=Control.MOUSE_FILTER_IGNORE;b.add_child(l);drive_buttons[input]=b
func layout_drive()->void:
 var s:=get_viewport().get_visible_rect().size
 drive_buttons.left.position=Vector2(22,s.y-105);drive_buttons.right.position=Vector2(125,s.y-105);drive_buttons.forward.position=Vector2(s.x-115,s.y-258);drive_buttons.back.position=Vector2(s.x-115,s.y-168)
func release_drive()->void:
 for input in drive_buttons:Input.action_release(input)
func update_state()->void:
 var mounted:=vehicle.has_driver();ignition.visible=mounted;action.text="EXIT [E]" if mounted else "INTERACT [E]"
 for b in drive_buttons.values():b.visible=mounted and not get_tree().paused
 if last_mounted and not mounted:release_drive()
 if mounted:prompt_label.text=vehicle.last_message
 last_mounted=mounted
func toggle_pause()->void:
 var paused:=not get_tree().paused;release_drive()
 if not vehicle.has_driver():player.set_control(not paused)
 if vehicle.engine_running:vehicle.engine.stream_paused=paused
 get_tree().paused=paused;pause_panel.visible=paused;update_state()
func _process(_dt:float)->void:
 if not is_instance_valid(vehicle):return
 var mounted:=vehicle.has_driver();status.text="%s | %s km/h\nWASD / touchscreen • F ignition • V view"%["ENGINE ON" if vehicle.engine_running else "ENGINE OFF",str(snappedf(absf(vehicle.actual_driven_speed)*3.6,.1))] if mounted else "ON FOOT | approach cab to enter\nWASD / drag • E interact"
 if mounted:prompt_label.text=vehicle.last_message
