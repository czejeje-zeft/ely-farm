extends "res://sim_goods_shop_hud_s4.gd"
class_name SimGoodsShopHudS4R2
## Isolated responsive visual revision. All ledger, modal arbitration, input,
## quote/transaction guards, Save and physical-transfer policy stay in S4.
const DESKTOP_HIT:=48.
const MOBILE_HIT:=60.
const DESKTOP_ROW:=54.
const MOBILE_ROW:=64.
var content:BoxContainer
var details_panel:PanelContainer
var detail_stack:VBoxContainer
var step_group:HBoxContainer
var product_hint:Label
var details_heading:Label
var row_minimum:float=54.
func install(parent:Control,ledger:Ledger,shop_id:String,zones:Array[String],is_mobile:bool,safe_provider:Callable,can_open:Callable,showing:Callable,closing:Callable,category_rules:Dictionary={})->bool:
 if not super.install(parent,ledger,shop_id,zones,is_mobile,safe_provider,can_open,showing,closing,category_rules):return false
 row_minimum=MOBILE_ROW if mobile else DESKTOP_ROW
 var stack:VBoxContainer=panel.get_child(0)
 stack.add_theme_constant_override("separation",6)
 # The main list owns the vertical space instead of being squeezed by three
 # bottom action rows. Details/actions live alongside it in landscape.
 content=BoxContainer.new();content.name="S4R2ResponsiveContent";content.vertical=false;content.size_flags_vertical=Control.SIZE_EXPAND_FILL;content.size_flags_horizontal=Control.SIZE_EXPAND_FILL;content.add_theme_constant_override("separation",12);stack.add_child(content)
 var left:=VBoxContainer.new();left.size_flags_horizontal=Control.SIZE_EXPAND_FILL;left.size_flags_vertical=Control.SIZE_EXPAND_FILL;left.add_theme_constant_override("separation",5);content.add_child(left)
 product_hint=label("Stock",16);left.add_child(product_hint)
 scroll.reparent(left);scroll.custom_minimum_size.y=160.;scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 details_panel=PanelContainer.new();details_panel.name="S4R2ItemDetail";details_panel.custom_minimum_size.x=348. if mobile else 320.;details_panel.size_flags_vertical=Control.SIZE_EXPAND_FILL;content.add_child(details_panel)
 var style:=StyleBoxFlat.new();style.bg_color=Color(.07,.15,.115,.82);style.border_color=Color(.38,.54,.45,.70);style.set_border_width_all(1);style.set_corner_radius_all(8);style.content_margin_left=12;style.content_margin_right=12;style.content_margin_top=12;style.content_margin_bottom=12;details_panel.add_theme_stylebox_override("panel",style)
 detail_stack=VBoxContainer.new();detail_stack.add_theme_constant_override("separation",9);details_panel.add_child(detail_stack)
 details_heading=label("Selection",21);detail_stack.add_child(details_heading)
 quote_label.reparent(detail_stack);quote_label.size_flags_vertical=Control.SIZE_EXPAND_FILL;quote_label.vertical_alignment=VERTICAL_ALIGNMENT_TOP
 quantity_group.reparent(detail_stack);quantity_group.add_theme_constant_override("separation",4)
 step_group=HBoxContainer.new();step_group.add_theme_constant_override("separation",4);detail_stack.add_child(step_group)
 for id in ["step","max"]:
  var b:Button=buttons[id];b.reparent(step_group);b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 action_group.reparent(detail_stack);action_group.add_theme_constant_override("separation",5)
 buttons.commit.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 feedback.reparent(detail_stack);detail_stack.move_child(feedback,action_group.get_index());feedback.custom_minimum_size.y=24.
 header.add_theme_font_size_override("font_size",21);zone_summary.add_theme_font_size_override("font_size",15);quote_label.add_theme_font_size_override("font_size",17)
 layout();return true
func button(txt:String,w:float,h:float,cb:Callable)->Button:
 var row:bool=is_equal_approx(h,64.) and w==0.
 var height:float=(MOBILE_ROW if mobile else DESKTOP_ROW) if row else (MOBILE_HIT if mobile else DESKTOP_HIT)
 # Preserve label fit. Only original square +/- controls get square hit targets.
 var width:float=height if is_equal_approx(w,HIT) else w
 var b:Button=super.button(txt,width,height,cb)
 b.add_theme_font_size_override("font_size",17 if row else 18)
 if row:
  b.alignment=HORIZONTAL_ALIGNMENT_LEFT
  var sty:=StyleBoxFlat.new();sty.bg_color=Color(.08,.145,.112,.94);sty.set_corner_radius_all(5);sty.content_margin_left=11;sty.content_margin_right=9;sty.content_margin_top=4;sty.content_margin_bottom=4;b.add_theme_stylebox_override("normal",sty)
  var hover:=sty.duplicate() as StyleBoxFlat;hover.bg_color=Color(.15,.27,.19);b.add_theme_stylebox_override("hover",hover)
  var down:=sty.duplicate() as StyleBoxFlat;down.bg_color=Color(.22,.34,.25);b.add_theme_stylebox_override("pressed",down)
 return b
func refresh_rows()->void:
 super.refresh_rows()
 if not is_instance_valid(content):return
 product_hint.text="%d stock items · scroll to browse"%item_buttons.size()
 var selected_style:=StyleBoxFlat.new();selected_style.bg_color=Color(.16,.31,.21,.98);selected_style.border_color=Color(.47,.74,.55,.75);selected_style.set_border_width_all(1);selected_style.set_corner_radius_all(5)
 for tab in ["buy","sell","storage"]:
  buttons[tab].add_theme_stylebox_override("disabled",selected_style);buttons[tab].add_theme_color_override("font_disabled_color",Color(.92,.99,.94))
 step_group.visible=quantity_group.visible
 # Two logical lines, readable at the narrower list width. Original tooltip
 # remains full text so neither quantity nor price is ever discarded.
 for id in item_buttons:
  var b:Button=item_buttons[id];var old:String=b.text;var split:=old.find(" · ")
  if split>=0:b.text=old.substr(0,split)+"\n"+old.substr(split+3)
 details_heading.text="Stock details" if mode=="storage" and not allow_storage_transfer else "Order details" if mode=="buy" else "Dispatch details" if mode=="sell" else "Transfer details"
func update_quote()->void:
 super.update_quote()
 if is_instance_valid(step_group):step_group.visible=quantity_group.visible
 if is_instance_valid(feedback):feedback.visible=action_group.visible
func layout()->void:
 if not is_instance_valid(modal):return
 var v:=get_viewport().get_visible_rect();var e:Dictionary=safe_get.call() if safe_get.is_valid() else {"left":16.,"right":16.,"top":16.,"bottom":16.};var valid:=Rect2(v.position+Vector2(e.left,e.top),v.size-Vector2(e.left+e.right,e.top+e.bottom))
 var w:=minf(1120.,valid.size.x-12.);var h:=minf(690.,valid.size.y-12.);panel.position=valid.get_center()-Vector2(w,h)*.5;panel.size=Vector2(w,h);last_layout=str(v)+str(e)
 if is_instance_valid(content):
  var narrow:bool=w<820.
  content.vertical=narrow
  details_panel.custom_minimum_size.x=0. if narrow else (348. if mobile else 320.)
  details_panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL if narrow else Control.SIZE_FILL
  details_panel.size_flags_vertical=Control.SIZE_FILL if narrow else Control.SIZE_EXPAND_FILL
  scroll.custom_minimum_size.y=110. if narrow else 160.
func visible_rows()->int:
 if not is_instance_valid(scroll):return 0
 var v:=scroll.get_global_rect();var count:int=0
 for b in item_buttons.values():
  var r:Rect2=b.get_global_rect();var hit:=r.intersection(v)
  if hit.has_area() and hit.size.y>=r.size.y-1.:count+=1
 return count
func layout_receipt()->Dictionary:
 return {"logical_view":str(get_viewport().get_visible_rect()),"panel":str(panel.get_global_rect()),"scroll":str(scroll.get_global_rect()),"detail":str(details_panel.get_global_rect()),"list_rows_fully_visible":visible_rows(),"list_total":item_buttons.size(),"row_minimum_logical":row_minimum,"primary_hit_logical":MOBILE_HIT if mobile else DESKTOP_HIT,"two_columns":not content.vertical,"physical_android":OS.has_feature("android")}
