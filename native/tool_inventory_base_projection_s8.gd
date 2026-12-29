extends RefCounted
class_name ToolInventoryBaseProjectionS8
## The original A30 pre-runtime inventory validator must see only its three
## static IDs. Keep complete v2 data untouched for later authoritative
## S8 validation against the restored canonical ledger.
const C=preload("res://tool_custody_s8.gd")
static func project(data:Dictionary)->Dictionary:
 if data.get("version")==1:return data
 if data.get("version")!=2 or not data.get("items") is Dictionary or not data.get("purchased") is Dictionary:return {}
 var items:Dictionary={}
 for id in C.STATIC_KINDS:
  if not data.items.has(id) or not data.items[id] is Dictionary or data.items[id].get("kind")!=C.STATIC_KINDS[id]:return {}
  items[id]=data.items[id].duplicate(true)
 for id in data.items:
  if C.STATIC_KINDS.has(id):continue
  if not id is String or not id.begins_with("purchased-tool:") or not data.purchased.has(id):return {}
 var selected:Variant=data.get("equipped","")
 if not selected is String or (selected!="" and (not data.items.has(selected) or not data.items[selected] is Dictionary or data.items[selected].get("location")!="inventory")):return {}
 return {"version":1,"items":items,"equipped":selected if items.has(selected) else ""}
