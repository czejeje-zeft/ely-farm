extends Node
const Catalog=preload("res://sim_economy_catalog_s4.gd")
const Ledger=preload("res://sim_goods_ledger_s4.gd")
const Shop=preload("res://sim_goods_shop_hud_s4r2.gd")
var proof:Array=[]
func _ready()->void:call_deferred("run")
func frames(n:int=10)->void:
 for i in range(n):await get_tree().process_frame
func run()->void:
 for spec in [[Vector2i(1280,720),false],[Vector2i(1600,720),true],[Vector2i(1280,720),true]]:
  var vp:=SubViewport.new();vp.size=spec[0];vp.disable_3d=true;vp.render_target_update_mode=SubViewport.UPDATE_DISABLED;add_child(vp)
  var parent:=Control.new();vp.add_child(parent);parent.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
  var goods=Ledger.new();assert(goods.setup(Catalog.catalog(),Catalog.zones(),Catalog.INITIAL_CASH) and Catalog.bootstrap_new_game(goods,1700000000))
  var h=Shop.new();vp.add_child(h);var zones:Array[String]=["farm","kitchen-dry","tool-store","seedbank","feedbank"]
  var safe:Dictionary={"left":76.,"right":108.,"top":30.,"bottom":24.} if spec[1] else {"left":16.,"right":16.,"top":16.,"bottom":16.}
  assert(h.install(parent,goods,"shop",zones,bool(spec[1]),func():return safe,func():return true,func():pass,func():pass,{"kitchen-dry":["Kitchen"],"tool-store":["Tools"],"seedbank":["Propagation"],"feedbank":["Farm produce","Feed & residue"]}))
  assert(h.open_panel("buy") and h.to_zone()=="kitchen-dry");await frames(15)
  var r:Rect2=vp.get_visible_rect();var inset:=Rect2(r.position+Vector2(safe.left,safe.top),r.size-Vector2(safe.left+safe.right,safe.top+safe.bottom))
  var rec:Dictionary=h.layout_receipt();rec["mobile_synthetic"]=spec[1];rec["safe_rect"]=str(inset)
  assert(inset.grow(1.).encloses(h.panel.get_global_rect()),str(rec));assert(h.visible_rows()>=4 and rec.two_columns,str(rec))
  for b in h.buttons.values():
   if b.is_visible_in_tree():assert(inset.grow(1.).encloses(b.get_global_rect()) and b.size.y>=(56. if spec[1] else 44.),str(b.get_global_rect()))
  # Actual logical layout after item selection: details can wrap without eating list.
  h.select_item("egg");await frames();rec["selected_visible_rows"]=h.visible_rows();assert(h.visible_rows()>=4,str(rec))
  assert(inset.grow(1.).encloses(h.buttons.commit.get_global_rect()))
  h.allow_storage_transfer=false;h.choose_mode("storage");await frames();assert(not h.quantity_group.visible and not h.step_group.visible and not h.action_group.visible and not h.feedback.visible)
  rec["remote_storage_read_only"]=true;proof.append(rec);h.close_panel();vp.queue_free();await frames()
 print("S4R2_SHOP_RESPONSIVE_LAYOUT_PASS ",proof)
 get_tree().quit()
