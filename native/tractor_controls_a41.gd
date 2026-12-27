extends Control
class_name TractorControlsA41
var tractor:FarmTractorA41
var drive:Dictionary={}
var status:Label
var start_button:Button
var exit_button:Button
var visible_controls:bool=false
func _ready()->void:
 mouse_filter=Control.MOUSE_FILTER_IGNORE;set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 status=Label.new();add_child(status);status.set_anchors_preset(Control.PRESET_CENTER_BOTTOM);status.offset_left=-200;status.offset_right=200;status.offset_top=-170;status.offset_bottom=-135;status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;status.add_theme_constant_override("outline_size",5)
 var row:=HBoxContainer.new();add_child(row);row.set_anchors_preset(Control.PRESET_CENTER_BOTTOM);row.offset_left=-170;row.offset_right=170;row.offset_top=-74;row.offset_bottom=-14
 start_button=Button.new();start_button.custom_minimum_size=Vector2(170,56);start_button.text="IGNITION [F]";row.add_child(start_button);start_button.pressed.connect(tractor.ignition)
 exit_button=Button.new();exit_button.custom_minimum_size=Vector2(170,56);exit_button.text="EXIT [E]";row.add_child(exit_button);exit_button.pressed.connect(tractor.dismount)
 for spec in [["left","LEFT"],["right","RIGHT"],["forward","GO"],["back","REV"]]:
  var b:=TouchScreenButton.new();b.action=spec[0];b.texture_normal=tex(Color(.09,.17,.13,.86));b.texture_pressed=tex(Color(.30,.46,.22,.95));var sh:=RectangleShape2D.new();sh.size=Vector2(86,76);b.shape=sh;b.shape_centered=true;b.passby_press=false;add_child(b)
  var l:=Label.new();l.text=spec[1];l.position=Vector2(0,20);l.size=Vector2(86,55);l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;l.mouse_filter=Control.MOUSE_FILTER_IGNORE;l.add_theme_font_size_override("font_size",19);b.add_child(l);drive[spec[0]]=b
 get_viewport().size_changed.connect(layout);layout();set_active(false)
func tex(c:Color)->ImageTexture:
 var im:=Image.create(86,76,false,Image.FORMAT_RGBA8);im.fill(c);return ImageTexture.create_from_image(im)
func layout()->void:
 var s:=get_viewport().get_visible_rect().size
 drive.left.position=Vector2(20,s.y-102);drive.right.position=Vector2(120,s.y-102);drive.forward.position=Vector2(s.x-105,s.y-198);drive.back.position=Vector2(s.x-105,s.y-108)
func set_active(active:bool)->void:
 if visible_controls and not active:
  for a in drive:Input.action_release(a)
 visible_controls=active;visible=active
func _process(_dt:float)->void:
 if not visible_controls:return
 status.text="%s | %.1f km/h | %.1f m"%["ENGINE ON" if tractor.engine_running else "ENGINE OFF",absf(tractor.actual_driven_speed)*3.6,tractor.odometer]
 start_button.text="STOP ENGINE [F]" if tractor.engine_running else "IGNITION [F]"
