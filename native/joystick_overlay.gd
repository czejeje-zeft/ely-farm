extends Control
class_name JoystickOverlay
var player:EstatePlayer
func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
func _process(_delta:float)->void:
	queue_redraw()
func _draw()->void:
	if not is_instance_valid(player) or not player.control_enabled or not OS.has_feature("mobile"):return
	var p:=player.touch_origin if player.touch_move_id!=-1 else Vector2(112,size.y-125)
	var k:=p+player.touch_move*75.0
	draw_circle(p,76.0,Color(0.04,0.08,0.06,.19))
	draw_arc(p,76,0,TAU,48,Color(1,1,1,.33),2)
	draw_circle(k,27,Color(1,1,1,.25))

