extends RefCounted
class_name ToolCustodyS8
## Unique purchased tools are projections of the existing canonical ledger.
## Static source tools remain separate and never become saleable stock.
const Ledger=preload("res://sim_goods_ledger_s4.gd")
const Inv=preload("res://estate_inventory.gd")
const Clock=preload("res://sim_world_clock_s0.gd")
const STORE="tool-store"
const ISSUED="tool-issued"
const KINDS={"spade":"rusted_spade_01","watering-can":"watering_can_metal_01","bucket":"wooden_bucket_01"}
const STATIC_KINDS={"field-spade":"rusted_spade_01","watering-can":"watering_can_metal_01","wooden-bucket":"wooden_bucket_01"}
const MAX_PURCHASE_UNITS=1000
var goods:Ledger
var inventory:Inv
var clock:Clock
var records:Dictionary={}
var static_ids:Dictionary={}
var last_error:String=""
signal changed
static func extend_zones(zones:Dictionary)->Dictionary:
 var z:=zones.duplicate(true);assert(z.has(STORE) and not z.has(ISSUED))
 # Capacity bounds active physical custody, not additional public storage.
 # All issued/dropped objects remain private, and the bag itself is 8 slots.
 z[ISSUED]={"label":"Issued physical tool custody","capacity_mg":120000000,"capacity_ul":250000000,"private_station":true}
 return z
static func upgrade_ledger_state_v1(old:Dictionary,zones:Dictionary)->Dictionary:
 if int(old.get("version",0))!=1 or not old.get("lots") is Dictionary or not zones.has(ISSUED):return {}
 var out:=old.duplicate(true);var lots:Dictionary=out.lots
 if lots.has(ISSUED):return out if lots.size()==zones.size() else {}
 if lots.size()!=zones.size()-1:return {}
 for key in zones:
  if key!=ISSUED and not lots.has(key):return {}
 lots[ISSUED]=[];return out
func configure(g:Ledger,i:Inv,c:Clock)->bool:
 if not is_instance_valid(g) or not is_instance_valid(i) or not is_instance_valid(c) or not g.zones.has(STORE) or not g.zones.has(ISSUED) or not bool(g.zones[ISSUED].get("private_station",false)):return false
 if i.items.size()!=STATIC_KINDS.size():return false
 for id in STATIC_KINDS:
  if not i.items.has(id) or i.items[id].kind!=STATIC_KINDS[id]:return false
 goods=g;inventory=i;clock=c;static_ids=STATIC_KINDS.duplicate(true);return true
static func supported(item:String)->bool:return KINDS.has(item)
static func asset_kind(item:String)->String:return str(KINDS.get(item,""))
static func uid_for(tx:String,ordinal:int)->String:return "purchased-tool:"+tx.sha256_text()+":"+str(ordinal)
static func movement_id(uid:String,req:String,op:String)->String:return "tool-custody:"+uid+":"+req.sha256_text()+":"+op
func fail(reason:String)->Dictionary:
 last_error=reason;return {"ok":false,"reason":reason}
func buy_source_ok(tx:String,item:String)->bool:
 var t:Dictionary=goods.transactions.get(tx,{});var d:Dictionary=t.get("details",{})
 return bool(t.get("ok",false)) and t.get("kind")=="buy" and t.get("transaction_id")==tx and d.get("from")=="shop" and d.get("to")==STORE and d.get("item_id")==item and int(d.get("qty_base",0))>0 and int(d.get("qty_base",0))<=MAX_PURCHASE_UNITS and int(t.get("cash_before_idr",-1))-int(t.get("cash_after_idr",-1))==int(d.get("total_idr",-2)) and int(d.get("total_idr",0))>0
func movement_ok(uid:String,e:Dictionary,item:String,op:String)->bool:
 var req:String=str(e.get("request", ""));var tx:String=str(e.get("tx", ""))
 if req.is_empty() or tx!=movement_id(uid,req,op) or e.get("op")!=op:return false
 var t:Dictionary=goods.transactions.get(tx,{});var d:Dictionary=t.get("details",{});var from:String=STORE if op=="issue" else ISSUED;var to:String=ISSUED if op=="issue" else STORE
 var q:Dictionary=d.get("quantities",{})
 return bool(t.get("ok",false)) and t.get("kind")=="transfer_bundle" and t.get("transaction_id")==tx and d.get("from")==from and d.get("to")==to and q.size()==1 and int(q.get(item,0))==1 and int(t.get("cash_before_idr",-1))==int(t.get("cash_after_idr",-2))
func valid_item(rec:Variant,kind:String)->bool:
 if not rec is Dictionary or rec.get("kind")!=kind or rec.get("location") not in ["world","inventory"]:return false
 var p:Variant=rec.get("position")
 if not p is Array or p.size()!=3:return false
 for v in p:
  if not (v is int or v is float) or not is_finite(float(v)):return false
 return true
func validate_data(rs:Dictionary,items:Dictionary,equipped:Variant)->bool:
 if not is_instance_valid(goods) or not is_instance_valid(inventory) or not equipped is String:return false
 var stored:Dictionary={};var issued:Dictionary={};var owned:Dictionary={};var purchases:Dictionary={};var moves:Dictionary={};var requests:Dictionary={};var count:int=0
 for id in static_ids:
  if not items.has(id) or not valid_item(items[id],static_ids[id]):return false
  owned[id]=true
  if items[id].location=="inventory":count+=1
 for uid in rs:
  if not rs[uid] is Dictionary:return false
  var record:Dictionary=rs[uid];var item:String=str(record.get("shop_item",""));var source:String=str(record.get("purchase_tx",""));var ord:float=float(record.get("ordinal",-1))
  if not supported(item) or not buy_source_ok(source,item) or not is_finite(ord) or floor(ord)!=ord or ord<0. or ord>=float(goods.transactions[source].details.qty_base) or uid!=uid_for(source,int(ord)) or record.get("kind")!=asset_kind(item):return false
  purchases[source]=int(purchases.get(source,0))+1
  if not record.get("events") is Array:return false
  var loc:String="storage"
  for event in record.events:
   if not event is Dictionary:return false
   var op:String="issue" if loc=="storage" else "return"
   if not movement_ok(uid,event,item,op) or moves.has(str(event.tx)) or requests.has(str(event.request)):return false
   moves[str(event.tx)]=true;requests[str(event.request)]=true;loc="issued" if op=="issue" else "storage"
  if record.get("location")!=loc:return false
  if loc=="storage":
   if items.has(uid):return false
   stored[item]=int(stored.get(item,0))+1
  else:
   if not items.has(uid) or not valid_item(items[uid],asset_kind(item)):return false
   owned[uid]=true;issued[item]=int(issued.get(item,0))+1
   if items[uid].location=="inventory":count+=1
 if owned.size()!=items.size() or count>Inv.CAPACITY:return false
 if equipped!="" and (not items.has(equipped) or items[equipped].location!="inventory"):return false
 for tx in goods.transactions:
  var t:Dictionary=goods.transactions[tx];var d:Dictionary=t.get("details",{});var item:String=str(d.get("item_id",""))
  if str(tx).begins_with("tool-custody:") and not moves.has(tx):return false
  if t.get("kind")=="buy" and supported(item):
   if not buy_source_ok(tx,item) or int(purchases.get(tx,0))!=int(d.qty_base):return false
  elif supported(item):
   # Legacy unsupported movements cannot silently create/erase physical tools.
   if not (t.get("kind")=="production" and d.get("zone")=="shop"):return false
  elif supported(str(d.get("output_item",""))):return false
  if d.get("quantities",{}) is Dictionary:
   for k in d.get("quantities",{}):
    if supported(k) and not moves.has(tx):return false
 for item in KINDS:
  if goods.stock(STORE,item)!=int(stored.get(item,0)) or goods.stock(ISSUED,item)!=int(issued.get(item,0)):return false
  for zone in goods.zones:
   if zone not in [STORE,ISSUED,"shop"] and goods.stock(zone,item)>0:return false
 for batch in goods.lots.get(ISSUED,[]):
  if not supported(str(batch.item_id)):return false
 return true
func valid()->bool:return validate_data(records,inventory.items,inventory.equipped)
func purchase(tx:String,item:String,qty:int)->Dictionary:
 if not supported(item):return fail("Tool unavailable: verified physical asset not installed")
 if not valid():return fail("Canonical tool custody mismatch")
 if qty<1 or qty>MAX_PURCHASE_UNITS:return fail("Invalid purchase quantity")
 if tx.is_empty() or tx.begins_with("tool-custody:"):return fail("Invalid purchase transaction")
 for n in range(qty):
  if records.has(uid_for(tx,n)):return fail("Duplicate purchased tool UID")
 var receipt:Dictionary=goods.buy(tx,"shop",STORE,item,qty)
 if not receipt.ok:return fail(str(receipt.reason))
 assert(buy_source_ok(tx,item));var ids:Array[String]=[]
 for n in range(qty):
  var uid:=uid_for(tx,n);records[uid]={"shop_item":item,"kind":asset_kind(item),"purchase_tx":tx,"ordinal":n,"location":"storage","events":[]};ids.append(uid)
 assert(valid());changed.emit();return {"ok":true,"canonical_receipt":receipt,"uids":ids,"storage_only":true}
func request_new(req:String)->bool:
 if req.is_empty():return false
 for id in records:
  for e in records[id].events:
   if e.request==req:return false
 return true
func issue(uid:String,req:String,position:Vector3,reachable:bool)->Dictionary:
 if not valid() or not reachable or not position.is_finite():return fail("Reach the actual tool store")
 if not records.has(uid) or records[uid].location!="storage" or not request_new(req):return fail("Tool unavailable or duplicate request")
 if inventory.slots().size()>=Inv.CAPACITY:return fail("Inventory full; no stock debited")
 var r:Dictionary=records[uid];var tx:=movement_id(uid,req,"issue");var result:Dictionary=goods.reserve_bundle(tx,STORE,ISSUED,{r.shop_item:1})
 if not result.ok:return fail(str(result.reason))
 # All fallible checks precede canonical transfer. No second owner or stock.
 r.location="issued";r.events.append({"tx":tx,"request":req,"op":"issue"});inventory.items[uid]={"kind":r.kind,"location":"inventory","position":[position.x,position.y,position.z]}
 assert(valid());inventory.changed.emit();changed.emit();return {"ok":true,"canonical_receipt":result,"uid":uid}
func return_tool(uid:String,req:String,reachable:bool)->Dictionary:
 if not valid() or not reachable:return fail("Reach the actual tool store")
 if not records.has(uid) or records[uid].location!="issued" or not inventory.items.has(uid) or inventory.items[uid].location!="inventory" or not request_new(req):return fail("Carry the issued tool; no static tools or duplicate returns")
 var r:Dictionary=records[uid];var tx:=movement_id(uid,req,"return");var result:Dictionary=goods.release_bundle(tx,ISSUED,STORE,{r.shop_item:1})
 if not result.ok:return fail(str(result.reason))
 r.location="storage";r.events.append({"tx":tx,"request":req,"op":"return"});inventory.items.erase(uid)
 if inventory.equipped==uid:inventory.equipped=""
 assert(valid());inventory.changed.emit();changed.emit();return {"ok":true,"canonical_receipt":result,"uid":uid}
func state()->Dictionary:
 assert(valid());return {"version":2,"items":inventory.items.duplicate(true),"equipped":inventory.equipped,"purchased":records.duplicate(true)}
func restore(data:Dictionary)->bool:
 if not data.get("items") is Dictionary:return false
 var version:int=int(data.get("version",0));var src:Dictionary={};var it:Dictionary=data.items
 if version==1:
  # Reconstruct only source-backed purchases still entirely in tool storage;
  # legacy static inventory is never treated as a merchant purchase.
  if it.size()!=static_ids.size():return false
  for tx in goods.transactions:
   var t:Dictionary=goods.transactions[tx];var d:Dictionary=t.get("details",{});var item:String=str(d.get("item_id",""))
   if t.get("kind")!="buy" or not supported(item):continue
   if not buy_source_ok(tx,item):return false
   for n in range(int(d.qty_base)):
    var uid:=uid_for(tx,n);src[uid]={"shop_item":item,"kind":asset_kind(item),"purchase_tx":tx,"ordinal":n,"location":"storage","events":[]}
 elif version==2 and data.get("purchased") is Dictionary:src=data.purchased
 else:return false
 var selected:Variant=data.get("equipped","")
 if not validate_data(src,it,selected):return false
 records=src.duplicate(true);inventory.items=it.duplicate(true);inventory.equipped=selected;inventory.changed.emit();changed.emit();return true
