extends RefCounted
class_name SimGoodsLedgerS4
## Independent mass/volume and IDR transaction ledger. Values are integer base
## units (g, ml, count), mg and microlitres; no real purchases or payments.
var catalog:Dictionary={}
var zones:Dictionary={}
var lots:Dictionary={}
var transactions:Dictionary={}
var cash_idr:int=0
const LIMIT:int=1000000000000 # cash IDR
const MAX_QTY:int=1000000000 # g/ml/count per transaction
const MAX_FACTOR:int=1000000000 # mg/ul per unit or IDR per standard quantity
const MAX_CAPACITY:int=1000000000000000

func setup(items:Dictionary,storage:Dictionary,starting_cash:int)->bool:
 if starting_cash<0 or starting_cash>LIMIT:return false
 for id in items:
  var d:Dictionary=items[id]
  if str(id).is_empty() or not d.get("unit","") in ["g","ml","count"] or int(d.get("mass_mg",-1))<0 or int(d.get("mass_mg",0))>MAX_FACTOR or int(d.get("volume_ul",-1))<0 or int(d.get("volume_ul",0))>MAX_FACTOR:return false
  if int(d.get("price_basis",0))<=0 or int(d.get("price_basis",0))>MAX_QTY or int(d.get("buy_idr",-1))<0 or int(d.get("buy_idr",0))>MAX_FACTOR or int(d.get("sell_idr",-1))<0 or int(d.get("sell_idr",0))>MAX_FACTOR:return false
  if int(d.sell_idr)>int(d.buy_idr):return false
 for id in storage:
  var d:Dictionary=storage[id]
  if str(id).is_empty() or int(d.get("capacity_mg",-1))<0 or int(d.get("capacity_mg",0))>MAX_CAPACITY or int(d.get("capacity_ul",-1))<0 or int(d.get("capacity_ul",0))>MAX_CAPACITY:return false
 catalog=items.duplicate(true);zones=storage.duplicate(true);lots={};transactions={};cash_idr=starting_cash
 for id in zones:lots[id]=[]
 return true

func stock(zone:String,item:String)->int:
 var total:int=0
 for batch in lots.get(zone,[]):
  if batch.item_id==item:total+=int(batch.qty_base)
 return total

func usage_for(bank:Dictionary,zone:String)->Dictionary:
 var mg:int=0;var ul:int=0;var quantities:Dictionary={};var dry_grams:Dictionary={}
 for b in bank.get(zone,[]):
  var qty:int=int(b.qty_base);var v:Dictionary=catalog[b.item_id]
  mg=mini(MAX_CAPACITY+1,mg+mini(MAX_CAPACITY+1,qty*int(v.mass_mg)));ul=mini(MAX_CAPACITY+1,ul+mini(MAX_CAPACITY+1,qty*int(v.volume_ul)));quantities[b.item_id]=int(quantities.get(b.item_id,0))+qty
  if b.has("dry_g"):dry_grams[b.item_id]=int(dry_grams.get(b.item_id,0))+int(b.dry_g)
 return {"mass_mg":mg,"volume_ul":ul,"quantities":quantities,"known_dry_g":dry_grams}

func stats(zone:String)->Dictionary:
 if not zones.has(zone):return {}
 var u:=usage_for(lots,zone);u["capacity_mg"]=int(zones[zone].capacity_mg);u["capacity_ul"]=int(zones[zone].capacity_ul);return u

func _valid_qty(qty:int)->bool:return qty>0 and qty<=MAX_QTY
func _duplicate(tx:String)->bool:return tx.is_empty() or transactions.has(tx)
func _fail(reason:String)->Dictionary:return {"ok":false,"reason":reason}
func _fits(bank:Dictionary,zone:String)->bool:
 var u:=usage_for(bank,zone);return int(u.mass_mg)<=int(zones[zone].capacity_mg) and int(u.volume_ul)<=int(zones[zone].capacity_ul)

func _add(bank:Dictionary,zone:String,item:String,qty:int,stamp:int,source:String,id:String,quality:int=1000,meta:Dictionary={})->void:
 var batch:Dictionary={"lot_id":id,"item_id":item,"qty_base":qty,"created_game_s":stamp,"source":source,"quality":quality}
 if meta.has("dry_g"):
  batch["dry_g"]=int(meta.dry_g);batch["moisture_fraction"]=1.0-float(meta.dry_g)/float(qty)
 if meta.has("tradable"):batch["tradable"]=bool(meta.tradable)
 if meta.has("source_event"):batch["source_event"]=str(meta.source_event)
 bank[zone].append(batch)
@warning_ignore("integer_division")
func _split_dry(total_dry:int,count:int,total_qty:int)->int:
 return (total_dry*count)/total_qty

func _take(bank:Dictionary,zone:String,item:String,qty:int)->Dictionary:
 if not zones.has(zone) or not catalog.has(item) or not _valid_qty(qty):return _fail("invalid item/zone/quantity")
 var available:int=0
 for b in bank[zone]:
  if b.item_id==item:available+=int(b.qty_base)
 if available<qty:return _fail("insufficient stock")
 var arr:Array=bank[zone];arr.sort_custom(func(a,b):return int(a.created_game_s)<int(b.created_game_s) or (int(a.created_game_s)==int(b.created_game_s) and str(a.lot_id)<str(b.lot_id)))
 var received:Array=[];var remaining:int=qty;var kept:Array=[]
 for batch in arr:
  if remaining<=0 or batch.item_id!=item:kept.append(batch);continue
  var old_qty:int=int(batch.qty_base);var count:int=mini(remaining,old_qty);var split:Dictionary=batch.duplicate(true);split.qty_base=count;remaining-=count
  batch.qty_base=old_qty-count
  if batch.has("dry_g"):
   var allocated_dry:int=_split_dry(int(batch.dry_g),count,old_qty);split["dry_g"]=allocated_dry;split["moisture_fraction"]=1.0-float(allocated_dry)/float(count)
   batch["dry_g"]=int(batch.dry_g)-allocated_dry
   if int(batch.qty_base)>0:batch["moisture_fraction"]=1.0-float(batch.dry_g)/float(batch.qty_base)
  received.append(split)
  if int(batch.qty_base)>0:kept.append(batch)
 bank[zone]=kept;assert(remaining==0)
 return {"ok":true,"lots":received}

func _commit(tx:String,kind:String,bank:Dictionary,new_cash:int,details:Dictionary)->Dictionary:
 assert(not _duplicate(tx) and new_cash>=0)
 var receipt:Dictionary={"ok":true,"transaction_id":tx,"kind":kind,"cash_before_idr":cash_idr,"cash_after_idr":new_cash,"details":details}
 lots=bank;cash_idr=new_cash;transactions[tx]=receipt.duplicate(true);return receipt

func produce(tx:String,zone:String,item:String,qty:int,stamp:int,source:String)->Dictionary:
 # Only trusted production/replenishment subsystem calls this event; not a UI button.
 if _duplicate(tx):return _fail("duplicate transaction or empty id")
 if not zones.has(zone) or not catalog.has(item) or not _valid_qty(qty) or stamp<0 or source.is_empty():return _fail("invalid production")
 var bank:Dictionary=lots.duplicate(true);_add(bank,zone,item,qty,stamp,source,tx+":0")
 if not _fits(bank,zone):return _fail("storage capacity")
 return _commit(tx,"production",bank,cash_idr,{"zone":zone,"item_id":item,"qty_base":qty,"source":source})

func produce_bundle(tx:String,zone:String,harvest_lots:Array,stamp:int,source:String)->Dictionary:
 # Trusted farm event only; crop harvest + storage should share one rollback
 # boundary. Non-stored biological losses stay in the crop receipt, never sold.
 if _duplicate(tx):return _fail("duplicate transaction or empty id")
 if not zones.has(zone) or harvest_lots.is_empty() or stamp<0 or source.is_empty():return _fail("invalid harvest deposit")
 var bank:Dictionary=lots.duplicate(true);var n:int=0
 for row in harvest_lots:
  if not row is Dictionary:return _fail("invalid harvest batch")
  var item:String=str(row.get("item_id",""));var q:float=float(row.get("qty_base",0))
  if not catalog.has(item) or not is_finite(q) or floor(q)!=q or not _valid_qty(int(q)):return _fail("invalid harvest item or quantity")
  var meta:Dictionary=row.duplicate(true);meta["source_event"]=tx
  if row.has("dry_g"):
   var dm:float=float(row.dry_g)
   if catalog[item].unit!="g" or not is_finite(dm) or floor(dm)!=dm or dm<0. or dm>q:return _fail("invalid dry mass")
  _add(bank,zone,item,int(q),stamp,source,tx+":"+str(n),1000,meta);n+=1
 if not _fits(bank,zone):return _fail("storage capacity")
 return _commit(tx,"produce_bundle",bank,cash_idr,{"zone":zone,"source":source,"harvest_lots":harvest_lots.duplicate(true)})

func _move(tx:String,kind:String,from:String,to:String,item:String,qty:int,new_cash:int,details:Dictionary)->Dictionary:
 if _duplicate(tx):return _fail("duplicate transaction or empty id")
 if not zones.has(from) or not zones.has(to) or not catalog.has(item) or from==to or not _valid_qty(qty):return _fail("invalid transfer")
 if new_cash<0 or new_cash>LIMIT:return _fail("insufficient funds or limit")
 var bank:Dictionary=lots.duplicate(true);var consumed:=_take(bank,from,item,qty)
 if not consumed.ok:return consumed
 var n:int=0
 if kind=="sell":
  for b in consumed.lots:
   if not bool(b.get("tradable",true)):return _fail("batch is not saleable")
 for b in consumed.lots:
  _add(bank,to,item,int(b.qty_base),int(b.created_game_s),str(b.source),tx+":"+str(n),int(b.quality),b);n+=1
 if not _fits(bank,to):return _fail("storage capacity")
 details.merge({"from":from,"to":to,"item_id":item,"qty_base":qty},true)
 details["batches"]=consumed.lots.duplicate(true)
 return _commit(tx,kind,bank,new_cash,details)

func _private_zone(zone:String)->bool:
 return bool(zones.get(zone,{}).get("private_station",false))
func transfer(tx:String,from:String,to:String,item:String,qty:int)->Dictionary:
 if _private_zone(from) or _private_zone(to):return _fail("station reservation is not public stock")
 return _move(tx,"transfer",from,to,item,qty,cash_idr,{})

func transfer_bundle(tx:String,from:String,to:String,quantities:Dictionary)->Dictionary:
 # A station reservation is a real transfer into its dedicated storage zone.
 # All ingredient movements or all refunds succeed together; no partial debit.
 if _duplicate(tx):return _fail("duplicate transaction or empty id")
 if not zones.has(from) or not zones.has(to) or from==to or quantities.is_empty():return _fail("invalid bundle")
 var bank:Dictionary=lots.duplicate(true);var moved:Array=[];var n:int=0
 var items:Array=quantities.keys();items.sort()
 for item in items:
  var raw:float=float(quantities[item])
  if not is_finite(raw) or floor(raw)!=raw or not _valid_qty(int(raw)):return _fail("invalid bundle quantity")
  var taken:=_take(bank,from,str(item),int(raw))
  if not taken.ok:return taken
  for b in taken.lots:
   _add(bank,to,str(item),int(b.qty_base),int(b.created_game_s),str(b.source),tx+":"+str(n),int(b.quality),b)
   n+=1;moved.append(b)
 if not _fits(bank,to):return _fail("storage capacity")
 return _commit(tx,"transfer_bundle",bank,cash_idr,{"from":from,"to":to,"quantities":quantities.duplicate(true),"batches":moved})

func reserve_bundle(tx:String,from_zone:String,reserved_zone:String,items:Dictionary)->Dictionary:
 if _private_zone(from_zone) or not _private_zone(reserved_zone):return _fail("invalid reservation zones")
 return transfer_bundle(tx,from_zone,reserved_zone,items)
func release_bundle(tx:String,reserved_zone:String,to_zone:String,items:Dictionary)->Dictionary:
 if not _private_zone(reserved_zone) or _private_zone(to_zone):return _fail("invalid reservation refund zones")
 return transfer_bundle(tx,reserved_zone,to_zone,items)
func consume_bundle(tx:String,reserved_zone:String,items:Dictionary,reason:String)->Dictionary:
 if _duplicate(tx):return _fail("duplicate transaction or empty id")
 if not _private_zone(reserved_zone) or items.is_empty() or reason.is_empty():return _fail("invalid reserved meal")
 var bank:Dictionary=lots.duplicate(true);var consumed:Array=[];var keys:Array=items.keys();keys.sort()
 for item in keys:
  var raw:float=float(items[item])
  if not is_finite(raw) or floor(raw)!=raw or not _valid_qty(int(raw)):return _fail("invalid bundle quantity")
  var taken:=_take(bank,reserved_zone,str(item),int(raw))
  if not taken.ok:return taken
  consumed.append_array(taken.lots)
 return _commit(tx,"consume_bundle",bank,cash_idr,{"zone":reserved_zone,"quantities":items.duplicate(true),"reason":reason,"batches":consumed})

func snapshot(include_private:bool=false)->Dictionary:
 # Public inventory cannot expose station-reserved lots as saleable stock.
 var totals:Dictionary={}
 for zone in zones:
  if include_private or not _private_zone(zone):totals[zone]=stats(zone)
 return {"cash_idr":cash_idr,"zones":totals,"catalog":catalog.duplicate(true),"revision":transactions.size()}

@warning_ignore("integer_division")
func _unit_money(price:int,qty:int,basis:int,up:bool)->int:
 # Exact integer IDR; buy rounds up and sell down. Validated operands avoid overflow.
 var numerator:int=price*qty
 return (numerator+basis-1)/basis if up else numerator/basis

func buy(tx:String,shop_zone:String,destination:String,item:String,qty:int)->Dictionary:
 if _private_zone(shop_zone) or _private_zone(destination):return _fail("station reservation is not public stock")
 if not catalog.has(item) or not _valid_qty(qty):return _fail("invalid buy item or quantity")
 if not bool(catalog[item].get("buy_allowed",true)):return _fail("item not sold by shop")
 var d:Dictionary=catalog[item];var cost:int=_unit_money(int(d.buy_idr),qty,int(d.price_basis),true)
 return _move(tx,"buy",shop_zone,destination,item,qty,cash_idr-cost,{"price_basis":int(d.price_basis),"buy_idr":int(d.buy_idr),"total_idr":cost})

func sell(tx:String,from:String,shop_zone:String,item:String,qty:int)->Dictionary:
 if _private_zone(from) or _private_zone(shop_zone):return _fail("station reservation is not public stock")
 if not catalog.has(item) or not _valid_qty(qty):return _fail("invalid sell item or quantity")
 if not bool(catalog[item].get("sale_allowed",true)):return _fail("item not saleable")
 var d:Dictionary=catalog[item];var income:int=_unit_money(int(d.sell_idr),qty,int(d.price_basis),false)
 return _move(tx,"sell",from,shop_zone,item,qty,cash_idr+income,{"price_basis":int(d.price_basis),"sell_idr":int(d.sell_idr),"total_idr":income})

func consume(tx:String,zone:String,item:String,qty:int,reason:String)->Dictionary:
 if _duplicate(tx):return _fail("duplicate transaction or empty id")
 if reason.is_empty():return _fail("missing consumption reason")
 var bank:Dictionary=lots.duplicate(true);var taken:=_take(bank,zone,item,qty)
 if not taken.ok:return taken
 return _commit(tx,"consume",bank,cash_idr,{"zone":zone,"item_id":item,"qty_base":qty,"reason":reason,"batches":taken.lots})

func craft(tx:String,zone:String,out_zone:String,recipe:Dictionary,stamp:int)->Dictionary:
 # Recipe is validated by the station/recipe catalog before this transaction.
 if _duplicate(tx):return _fail("duplicate transaction or empty id")
 if not zones.has(zone) or not zones.has(out_zone) or stamp<0:return _fail("invalid station/storage")
 var ingredients:Dictionary=recipe.get("ingredients",{});var product:String=str(recipe.get("output_item",""));var qty:int=int(recipe.get("output_qty",0))
 if ingredients.is_empty() or not catalog.has(product) or not _valid_qty(qty) or str(recipe.get("id","")).is_empty():return _fail("invalid recipe")
 var bank:Dictionary=lots.duplicate(true);var input_lots:Array=[]
 for item in ingredients:
  var taken:=_take(bank,zone,item,int(ingredients[item]))
  if not taken.ok:return taken
  input_lots.append_array(taken.lots)
 _add(bank,out_zone,product,qty,stamp,"recipe:"+str(recipe.id),tx+":0")
 if not _fits(bank,out_zone):return _fail("storage capacity")
 return _commit(tx,"craft",bank,cash_idr,{"recipe":str(recipe.id),"consumed":input_lots,"output_item":product,"output_qty":qty,"zone":out_zone})

func state()->Dictionary:
 return {"version":1,"cash_idr":cash_idr,"lots":lots.duplicate(true),"transactions":transactions.duplicate(true)}

func restore(data:Dictionary)->bool:
 if int(data.get("version",0))!=1:return false
 var money:float=float(data.get("cash_idr",-1))
 if not is_finite(money) or money<0 or money>LIMIT or float(floor(money))!=money:return false
 var bank:Dictionary=data.get("lots",{});var txs:Dictionary=data.get("transactions",{})
 if bank.size()!=zones.size():return false
 var ids:Dictionary={}
 for zone in zones:
  if not bank.has(zone) or not bank[zone] is Array:return false
  for b in bank[zone]:
   if not b is Dictionary or not catalog.has(b.get("item_id","")):return false
   var q:float=float(b.get("qty_base",0));var id:String=str(b.get("lot_id",""))
   if not is_finite(q) or q<=0 or q>MAX_QTY or floor(q)!=q or id.is_empty() or ids.has(id):return false
   if int(b.get("created_game_s",-1))<0 or int(b.get("quality",-1))<0 or int(b.get("quality",1001))>1000:return false
   if b.has("dry_g"):
    var dm:float=float(b.dry_g)
    if catalog[b.item_id].unit!="g" or not is_finite(dm) or floor(dm)!=dm or dm<0. or dm>q:return false
   ids[id]=true
  if not _fits(bank,zone):return false
 for tx in txs:
  if str(tx).is_empty() or not txs[tx] is Dictionary or not bool(txs[tx].get("ok",false)) or txs[tx].get("transaction_id","")!=tx:return false
 cash_idr=int(money);lots=bank.duplicate(true);transactions=txs.duplicate(true);return true
