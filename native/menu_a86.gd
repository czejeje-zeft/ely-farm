extends Control
# Separate native game menu and candidate save; never touches a prior game slot.
const SAVE:String="user://elyfarm-a86-save.json"
const SETTINGS:String="user://elyfarm-a86-settings.json"
var settings:VBoxContainer
var actions:VBoxContainer
var new_game:Button
var continue_game:Button
var credits_panel:VBoxContainer
var menu_back:MenuBackRouterS10
func settings_path()->String:return "user://elyfarm-a86-ui-qa-settings.json" if "--a86-ui-qa" in OS.get_cmdline_user_args() else SETTINGS
func _ready()->void:
 var data:=GameState.read_json(settings_path());GameState.quality=0;GameState.render_quality=clampi(int(data.get("quality",0)),0,2);GameState.sensitivity=clampf(float(data.get("sensitivity",1.)),.4,2.5);GameState.adaptive_resolution=bool(data.get("adaptive_resolution",false));if "--a86-ground-qa" in OS.get_cmdline_user_args() or "--a86-resume-qa" in OS.get_cmdline_user_args() or "--a86-grip-qa" in OS.get_cmdline_user_args():GameState.quality=0;GameState.render_quality=0;GameState.adaptive_resolution=false
 var bg:=ColorRect.new();bg.color=Color("#102018");add_child(bg);bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var center:=CenterContainer.new();add_child(center);center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var panel:=PanelContainer.new();panel.custom_minimum_size=Vector2(460,0);var st:=StyleBoxFlat.new();st.bg_color=Color("#23362b");st.border_color=Color("#759278");st.set_border_width_all(1);st.set_corner_radius_all(16);st.content_margin_left=28;st.content_margin_right=28;st.content_margin_top=25;st.content_margin_bottom=25;panel.add_theme_stylebox_override("panel",st);center.add_child(panel)
 var v:=VBoxContainer.new();v.add_theme_constant_override("separation",10);panel.add_child(v)
 var title:=Label.new();title.text="ELY FARM";title.add_theme_font_size_override("font_size",46);title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;v.add_child(title)
 var desc:=Label.new();desc.text="400 x 250 m | Native estate candidate A86\nA quiet life, cultivated.";desc.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;v.add_child(desc)
 actions=VBoxContainer.new();actions.add_theme_constant_override("separation",7);v.add_child(actions)
 new_game=make_button(actions,"New estate",func():start(false));continue_game=make_button(actions,"Continue estate",func():start(true));var testing:bool="--a86-resume-qa" in OS.get_cmdline_user_args();continue_game.disabled=GameState.read_json("user://elyfarm-a86-qa-save.json" if testing else SAVE).get("version",0)!=2
 make_button(actions,"Settings",func():actions.hide();settings.show());make_button(actions,"Credits",func():show_credits(v));make_button(actions,"Quit",func():request_quit())
 settings=VBoxContainer.new();v.add_child(settings);settings.hide();var note:=Label.new();note.text="Render quality • same verified world assets\nAdaptive scaling off unless enabled.";note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;settings.add_child(note);var option:=OptionButton.new();for n in ["Eco | fixed 80% / 30 FPS target","Balanced | 90% + 2x MSAA","Detail | fixed 100% + 2x MSAA"]:option.add_item(n)
 option.select(GameState.render_quality);option.custom_minimum_size.y=48;settings.add_child(option)
 var adaptive:=CheckButton.new();adaptive.text="Adaptive resolution (Eco/Balanced; off by default)";adaptive.custom_minimum_size.y=48;adaptive.set_pressed_no_signal(GameState.adaptive_resolution);adaptive.disabled=GameState.render_quality==2;settings.add_child(adaptive)
 adaptive.toggled.connect(func(value:bool):GameState.adaptive_resolution=value;save_settings())
 option.item_selected.connect(func(i):GameState.render_quality=i;adaptive.disabled=i==2;save_settings())
 var slider:=HSlider.new();slider.min_value=.4;slider.max_value=2.5;slider.step=.1;slider.value=GameState.sensitivity;slider.value_changed.connect(func(f):GameState.sensitivity=f;save_settings());settings.add_child(slider);make_button(settings,"Back",func():close_settings())
 menu_back=MenuBackRouterS10.new();menu_back.name="MenuBackRouterS10";add_child(menu_back)
 if not menu_back.install(self):menu_back.queue_free();push_error("Menu Back router duplicate or invalid")
 if "--a86-ground-qa" in OS.get_cmdline_user_args() or "--a86-grip-qa" in OS.get_cmdline_user_args() or testing:call_deferred("test_menu",testing)
func make_button(p:Control,t:String,fn:Callable)->Button:
 var b:=Button.new();b.text=t;b.custom_minimum_size.y=49;b.add_theme_font_size_override("font_size",18);b.pressed.connect(fn);p.add_child(b);return b
func save_settings()->void:
 GameState.write_json(settings_path(),{"quality":GameState.render_quality,"sensitivity":GameState.sensitivity,"adaptive_resolution":GameState.adaptive_resolution})
func start(resume:bool)->void:
 GameState.resume_requested=resume;get_tree().change_scene_to_file("res://estate_a86.tscn")

func test_menu(resume:bool)->void:
 for i in range(8):await get_tree().process_frame
 var b:=continue_game if resume else new_game;assert(not b.disabled);var p:=b.get_global_rect().get_center();var m:=InputEventMouseMotion.new();m.position=p;m.global_position=p;get_viewport().push_input(m,true)
 print("A86_NATIVE_MENU_INPUT ","Continue" if resume else "New")
 var v:=get_viewport();var tree:=get_tree();var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=p;e.global_position=p;v.push_input(e,true);await tree.process_frame
 e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=false;e.position=p;e.global_position=p;v.push_input(e,true)

func close_settings()->void:
 if settings.visible:settings.hide();actions.show()
func close_credits()->void:
 if not is_instance_valid(credits_panel):return
 var box:=credits_panel;credits_panel=null;box.hide();box.queue_free();actions.show()
func request_quit()->void:
 if is_instance_valid(menu_back):menu_back.open_confirmation()
func show_credits(v:VBoxContainer)->void:
 if is_instance_valid(credits_panel):return
 actions.hide();settings.hide();var box:=VBoxContainer.new();v.add_child(box);credits_panel=box
 var gallery:=Label.new();gallery.text="Vehicle models: vinish.dev â€” CC BY 4.0\nFlagship Luxury Saloon, Luxury SUV, Desert Performance Pickup,\nRace Sport Bike, Jump Dirt Bike, Grand Touring Bike, City Scooter.\nCity Scooter bodywork adapted by ELY Farm.\nhttps://vinish.dev/free-3d-models/premium-vehicles\nhttps://creativecommons.org/licenses/by/4.0/\nBotanical crop models: Tevy (CC0 1.0), https://tevy.dev\nDecoded source and native-baked LODs adapted by ELY Farm.";gallery.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;gallery.custom_minimum_size.x=400;box.add_child(gallery)
 make_button(box,"Back",func():close_credits())
