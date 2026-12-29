extends RefCounted
class_name GameplayInputGateS9
## One query for actual world-owned UI. Earlier ancestor scenes do not have
## all late simulation panels, so absent optional members are not errors.
static func member(owner:Object,key:String)->Variant:
 if not is_instance_valid(owner):return null
 if key in owner:return owner.get(key)
 return null
static func visible(owner:Object,key:String)->bool:
 var c:Variant=member(owner,key)
 return is_instance_valid(c) and (c is CanvasItem or c is CanvasLayer) and bool(c.visible)
static func external_modal(world:Node)->bool:
 if not is_instance_valid(world):return true
 var kitchen:Variant=member(world,"kitchen_ui")
 var needs:Variant=member(world,"needs_ui")
 var store:Variant=member(world,"store_ui8")
 var needs_active:Variant=member(needs,"active_station")
 return visible(member(world,"farm_shop"),"modal") or (is_instance_valid(kitchen) and kitchen.has_method("modal_active") and bool(kitchen.call("modal_active"))) or (needs_active is String and not needs_active.is_empty()) or visible(member(world,"calendar_hud"),"modal") or visible(member(world,"life_hud"),"modal") or visible(store,"root")
static func any_modal(world:Node)->bool:
 return external_modal(world) or visible(world,"pause_ui") or visible(world,"map_ui") or visible(member(world,"shortcuts89"),"menu_panel")
static func mounted(world:Node)->bool:
 if not is_instance_valid(world):return false
 var tractor:Variant=member(world,"tractor")
 return (is_instance_valid(tractor) and tractor.has_method("has_driver") and bool(tractor.call("has_driver"))) or (world.has_method("active_car") and world.call("active_car")!=null) or (world.has_method("active_bike") and world.call("active_bike")!=null)
static func world_available(world:Node,actor:EstatePlayer)->bool:
 return is_instance_valid(actor) and actor.application_input_available() and not any_modal(world) and (actor.control_enabled or mounted(world))
static func walking_available(world:Node,actor:EstatePlayer)->bool:
 return world_available(world,actor) and actor.control_enabled and not mounted(world)
