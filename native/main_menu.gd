extends Control
var main_box: VBoxContainer
var settings_box: VBoxContainer

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if "--smoke" in args or "--qa" in args:
		get_tree().call_deferred("change_scene_to_file","res://main.tscn")
		return
	if "--world-smoke" in args or "--world-qa" in args or "--lookdev" in args or "--lookdev-eco" in args or "--lookdev-probe" in args or "--lookdev-garage" in args or "--lookdev-v9" in args or "--lookdev-soft" in args or "--lookdev-soft-eco" in args or "--lookdev-climate" in args or "--lookdev-lawn" in args or "--lookdev-lawn-eco" in args or "--gate-smoke" in args or "--gate-qa" in args or "--gate-play" in args or "--water-qa" in args or "--water-eco-qa" in args or "--water-play" in args or "--lookdev-bermuda" in args or "--lookdev-bermuda-eco" in args or "--inventory-qa" in args or "--inventory-smoke" in args or "--inventory-play" in args:
		get_tree().call_deferred("change_scene_to_file","res://estate.tscn")
		return
	var bg:=ColorRect.new()
	bg.color=Color("#14271f")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var outer:=CenterContainer.new()
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(outer)
	var panel:=PanelContainer.new()
	panel.custom_minimum_size=Vector2(470,0)
	var sb:=StyleBoxFlat.new()
	sb.bg_color=Color("#23382c")
	sb.set_corner_radius_all(16)
	sb.set_border_width_all(1)
	sb.border_color=Color("#41634b")
	sb.content_margin_left=32;sb.content_margin_right=32;sb.content_margin_top=30;sb.content_margin_bottom=30
	panel.add_theme_stylebox_override("panel",sb)
	outer.add_child(panel)
	var box:=VBoxContainer.new()
	box.add_theme_constant_override("separation",14)
	panel.add_child(box)
	var title:=Label.new()
	title.text="ELY FARM"
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size",46)
	title.add_theme_color_override("font_color",Color("#e6e5d1"))
	box.add_child(title)
	var desc:=Label.new()
	desc.text="A quieter life, cultivated.\nNative estate sandbox · early development"
	desc.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	desc.add_theme_color_override("font_color",Color("#b5c8b4"))
	box.add_child(desc)
	main_box=VBoxContainer.new()
	main_box.add_theme_constant_override("separation",8)
	box.add_child(main_box)
	var cont:=button(main_box,"Continue",func():GameState.start_world(true))
	cont.disabled=not GameState.has_save()
	button(main_box,"New Game",func():GameState.start_world(false))
	button(main_box,"Settings",func():main_box.hide();settings_box.show())
	button(main_box,"Asset Lab",func():get_tree().change_scene_to_file("res://main.tscn"))
	button(main_box,"Quit",func():get_tree().quit())
	settings_box=VBoxContainer.new()
	settings_box.add_theme_constant_override("separation",10)
	box.add_child(settings_box);settings_box.hide()
	var q:=Label.new();q.text="Graphics preset";settings_box.add_child(q)
	var options:=OptionButton.new()
	for n in ["Eco · low-end / mobile","Balanced","Detail · experimental"]:
		options.add_item(n)
	options.select(GameState.quality)
	options.custom_minimum_size.y=50
	options.item_selected.connect(func(index:int):GameState.quality=index;GameState.save_settings())
	settings_box.add_child(options)
	var sense:=Label.new();sense.text="Look sensitivity";settings_box.add_child(sense)
	var slider:=HSlider.new()
	slider.min_value=.4;slider.max_value=2.5;slider.step=.1;slider.value=GameState.sensitivity
	slider.value_changed.connect(func(v:float):GameState.sensitivity=v;GameState.save_settings())
	settings_box.add_child(slider)
	button(settings_box,"Back",func():settings_box.hide();main_box.show())
	var foot:=Label.new()
	foot.text="10 ha  /  400 x 250 m  /  Windows & Android"
	foot.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	foot.add_theme_color_override("font_color",Color("#8da794"))
	box.add_child(foot)

func button(parent:BoxContainer,label:String,callback:Callable)->Button:
	var b:=Button.new();b.text=label
	b.custom_minimum_size=Vector2(0,52)
	b.add_theme_font_size_override("font_size",18)
	b.pressed.connect(callback);parent.add_child(b)
	return b

