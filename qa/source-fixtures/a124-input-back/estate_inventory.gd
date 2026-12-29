extends RefCounted
class_name EstateInventory
## Unique item ownership and strict serialization. The visual representation
## never owns a second copy. All changes pass this single state object.
signal changed
const CAPACITY:int=8
var items:Dictionary={}
var equipped:String=""
var last_error:String=""

func register_item(id:String,kind:String,position:Vector3)->bool:
	if id.is_empty() or kind.is_empty() or items.has(id) or not position.is_finite():return false
	items[id]={"kind":kind,"location":"world","position":[position.x,position.y,position.z]}
	return true

func slots()->Array[String]:
	var result:Array[String]=[]
	for id in items:
		if items[id]["location"]=="inventory":result.append(str(id))
	result.sort()
	return result

func world_position(id:String)->Vector3:
	var p:Array=items[id]["position"]
	return Vector3(float(p[0]),float(p[1]),float(p[2]))

func pickup(id:String,actor:Vector3,max_distance:float=3.8)->bool:
	last_error=""
	if not items.has(id) or items[id]["location"]!="world":
		last_error="Item is not available";return false
	if actor.distance_to(world_position(id))>max_distance:
		last_error="Out of reach";return false
	if slots().size()>=CAPACITY:
		last_error="Inventory full";return false
	items[id]["location"]="inventory";changed.emit();return true

func equip(id:String)->bool:
	last_error=""
	if not items.has(id) or items[id]["location"]!="inventory":
		last_error="Item not in inventory";return false
	equipped=id;changed.emit();return true

func unequip()->bool:
	if equipped.is_empty():return false
	equipped="";changed.emit();return true

func drop(id:String,pos:Vector3)->bool:
	last_error=""
	if not items.has(id) or items[id]["location"]!="inventory" or not pos.is_finite():
		last_error="Cannot drop item";return false
	if equipped==id:equipped=""
	items[id]["location"]="world";items[id]["position"]=[pos.x,pos.y,pos.z]
	changed.emit();return true

func state()->Dictionary:
	return {"version":1,"items":items.duplicate(true),"equipped":equipped}

func restore(data:Dictionary)->bool:
	if data.get("version")!=1 or not data.get("items") is Dictionary:return false
	var incoming:Dictionary=data["items"]
	if incoming.size()!=items.size():return false
	var count:int=0
	for id in items:
		if not incoming.has(id) or not incoming[id] is Dictionary:return false
		var rec:Dictionary=incoming[id]
		if rec.get("kind")!=items[id]["kind"] or rec.get("location") not in ["world","inventory"]:return false
		var p:Variant=rec.get("position")
		if not p is Array or p.size()!=3:return false
		for v in p:
			if not (v is float or v is int) or not is_finite(float(v)):return false
		if rec["location"]=="inventory":count+=1
	if count>CAPACITY:return false
	var selected:Variant=data.get("equipped","")
	if not selected is String:return false
	if selected!="" and (not incoming.has(selected) or incoming[selected]["location"]!="inventory"):return false
	items=incoming.duplicate(true);equipped=selected;changed.emit();return true
