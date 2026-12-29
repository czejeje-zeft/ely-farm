extends RefCounted
class_name SimKitchenJobsS4
## Canonical kitchen/bakery gameplay recipes and real ledger quantities. All
## prices are simulation fixtures, not a real grocery quote or nutrition facts.
## External world clock owns time; this station never advances it itself.
var ledger:SimGoodsLedgerS4
var clock:SimWorldClockS0
var recipes:Dictionary={}
var jobs:Dictionary={}
var completed:Array[Dictionary]=[]
var next_tx:int=1
var fixture_energy_wh:int=2400
var reserved_wh:int=0
var energy_used_wh:int=0
const STORAGE:Dictionary={
 "kitchen-dry":{"capacity_mg":20000000,"capacity_ul":35000000},
 "kitchen-fridge":{"capacity_mg":35000000,"capacity_ul":55000000},
 "kitchen-prep":{"capacity_mg":2500000,"capacity_ul":4000000},
 "kitchen-output":{"capacity_mg":3000000,"capacity_ul":6000000},
 "bakery-rack":{"capacity_mg":15000000,"capacity_ul":25000000},
 "bakery-prep":{"capacity_mg":2500000,"capacity_ul":4000000},
 "bakery-output":{"capacity_mg":4000000,"capacity_ul":8000000},
 "house-carried":{"capacity_mg":10000000,"capacity_ul":12000000},
 "kitchen-reserve-stove":{"capacity_mg":2500000,"capacity_ul":4000000,"private_station":true},
 "bakery-reserve-mixer":{"capacity_mg":2500000,"capacity_ul":4000000,"private_station":true},
 "bakery-reserve-bench":{"capacity_mg":2500000,"capacity_ul":4000000,"private_station":true},
 "bakery-reserve-oven":{"capacity_mg":2500000,"capacity_ul":4000000,"private_station":true}}
const RESERVE:Dictionary={"kitchen-stove":"kitchen-reserve-stove","bakery-mixer":"bakery-reserve-mixer","bakery-bench":"bakery-reserve-bench","bakery-oven":"bakery-reserve-oven"}
func item(unit:String,mass:int,volume:int,basis:int,buy:int,sell:int)->Dictionary:
 return {"unit":unit,"mass_mg":mass,"volume_ul":volume,"price_basis":basis,"buy_idr":buy,"sell_idr":sell}
func catalog()->Dictionary:
 return {"rice-raw":item("g",1000,1300,1000,14000,8500),"water-potable":item("ml",1000,1000,1000,2000,0),"egg":item("count",50000,52000,1,2500,1700),"oil":item("ml",920,1000,1000,18000,10000),"salt":item("g",1000,880,1000,12000,6000),"flour":item("g",1000,1700,1000,14000,8000),"milk":item("ml",1030,1000,1000,18000,12000),"butter":item("g",1000,1100,1000,110000,60000),"sugar":item("g",1000,1200,1000,16000,9000),"yeast":item("g",1000,1500,100,12000,6000),"cooked-rice":item("g",1000,1300,250,5000,2500),"omelette":item("g",1000,1100,100,9000,5000),"mixed-dough":item("g",1000,1250,500,20000,8000),"proofed-dough":item("g",1000,2000,500,22000,9000),"bread-roll":item("count",75000,175000,1,5000,3000),"cooked-maize":item("g",1000,1200,500,9000,4000)}
func recipe(id:String,station:String,ins:String,outs:String,ingredients:Dictionary,product:String,qty:int,seconds:int,wh:int,title:String)->Dictionary:
 return {"id":id,"station":station,"input_zone":ins,"output_zone":outs,"ingredients":ingredients,"output_item":product,"output_qty":qty,"duration_game_s":seconds,"energy_wh":wh,"title":title}
func get_recipes()->Dictionary:
 var out:Dictionary={
 "rice-pot":recipe("rice-pot","kitchen-stove","kitchen-prep","kitchen-output",{"rice-raw":150,"water-potable":225},"cooked-rice",350,1200,200,"Cook rice (350 g)"),
 "omelette-pan":recipe("omelette-pan","kitchen-stove","kitchen-prep","kitchen-output",{"egg":2,"oil":10,"salt":1},"omelette",100,360,60,"Cook omelette (100 g)"),
 "mix-roll-dough":recipe("mix-roll-dough","bakery-mixer","bakery-prep","bakery-prep",{"flour":250,"milk":150,"butter":40,"sugar":25,"egg":1,"yeast":5,"salt":3},"mixed-dough",525,480,20,"Mix bread roll dough (525 g)"),
 "proof-roll-dough":recipe("proof-roll-dough","bakery-bench","bakery-prep","bakery-prep",{"mixed-dough":525},"proofed-dough",525,3600,0,"Proof dough (1 game hour)"),
 "bake-rolls":recipe("bake-rolls","bakery-oven","bakery-prep","bakery-output",{"proofed-dough":525},"bread-roll",6,2100,350,"Preheat + bake 6 rolls")}
 # Whole grain from harvested field crate; no fictitious flour or milling.
 # Game-calibrated soaking/simmer effort, not a real food safety recipe.
 if ledger!=null and ledger.catalog.has("maize_grain"):
  out["whole-maize-pot"]=recipe("whole-maize-pot","kitchen-stove","kitchen-prep","kitchen-output",{"maize_grain":150,"water-potable":450,"salt":1},"cooked-maize",500,7200,650,"Simmer whole maize (500 g)")
 return out
func setup(goods:SimGoodsLedgerS4,world_clock:SimWorldClockS0,initial_energy_wh:int=-1)->bool:
 # Attach the existing canonical ledger without setup/produce/stock seeding.
 if not goods or not world_clock or initial_energy_wh < -1:return false
 var required:=catalog()
 for id in required:
  if not goods.catalog.has(id):return false
  for field in ["unit","mass_mg","volume_ul"]:
   if goods.catalog[id].get(field)!=required[id][field]:return false
 for id in STORAGE:
  if not goods.zones.has(id):return false
  if bool(goods.zones[id].get("private_station",false))!=bool(STORAGE[id].get("private_station",false)):return false
 ledger=goods;clock=world_clock;recipes=get_recipes()
 if initial_energy_wh>=0:fixture_energy_wh=initial_energy_wh
 return true
# Canonical ledger dates use the absolute nominal local UNIX calendar. Keep
# serialized appliance deadlines relative to the clock's elapsed game seconds.
func stamp()->int:return clock.local_unix()
func elapsed_s()->int:return int(clock.calendar().game_seconds)
func tx(prefix:String)->String:
 var id:="kitchen:%s:%d"%[prefix,next_tx];next_tx+=1;return id
func fail(reason:String)->Dictionary:return {"ok":false,"reason":reason}
func recipes_for(station:String)->Array[Dictionary]:
 var out:Array[Dictionary]=[]
 for recipe_id in recipes:
  if recipes[recipe_id].station==station:out.append(recipes[recipe_id].duplicate(true))
 return out
func is_private(zone:String)->bool:return bool(ledger.zones.get(zone,{}).get("private_station",false)) or zone in RESERVE.values()
func reserved_by_zone(zone:String,item:String)->int:
 # Public prep stock is already reduced by real atomic bundle transfer.
 return ledger.stock(zone,item) if is_private(zone) else 0
func transfer(from:String,to:String,item_id:String,qty:int)->Dictionary:
 if from==to or not ledger.zones.has(from) or not ledger.zones.has(to) or not ledger.catalog.has(item_id) or qty<=0:return fail("Invalid storage transfer")
 if is_private(from) or is_private(to):return fail("Private appliance reservation; use Return on the station")
 if ledger.stock(from,item_id)<qty:return fail("Insufficient public stock")
 return ledger.transfer(tx("transfer"),from,to,item_id,qty)
func prospective_fits(r:Dictionary)->bool:
 var s:Dictionary=ledger.stats(r.output_zone);var mg:int=int(s.mass_mg);var ul:int=int(s.volume_ul)
 if r.input_zone==r.output_zone:
  for id in r.ingredients:
   var d:Dictionary=ledger.catalog[id];mg-=int(r.ingredients[id])*int(d.mass_mg);ul-=int(r.ingredients[id])*int(d.volume_ul)
 var out:Dictionary=ledger.catalog[r.output_item];mg+=int(r.output_qty)*int(out.mass_mg);ul+=int(r.output_qty)*int(out.volume_ul)
 return mg<=int(s.capacity_mg) and ul<=int(s.capacity_ul)
func availability(station:String,recipe_id:String)->Dictionary:
 # Read-only, same guard used by real reservation and presentation.
 if jobs.has(station):return fail("Appliance already has a job or blocked return")
 if not recipes.has(recipe_id) or not RESERVE.has(station):return fail("Unknown recipe")
 var r:Dictionary=recipes[recipe_id]
 if r.station!=station:return fail("Recipe requires different appliance")
 if fixture_energy_wh-reserved_wh<int(r.energy_wh):return fail("Insufficient fixture energy")
 var reserve:String=RESERVE[station]
 if not ledger.stats(reserve).quantities.is_empty():return fail("Private reserve must be returned before new job")
 for id in r.ingredients:
  if ledger.stock(r.input_zone,id)<int(r.ingredients[id]):return fail("Missing %d %s in %s" % [int(r.ingredients[id])-ledger.stock(r.input_zone,id),id,r.input_zone])
 if not prospective_fits(r):return fail("Output storage lacks mass/volume capacity")
 return {"ok":true,"reason":"","recipe_id":recipe_id}
func start(station:String,recipe_id:String)->Dictionary:
 var check:=availability(station,recipe_id)
 if not check.ok:return check
 var r:Dictionary=recipes[recipe_id]
 var reserve:String=RESERVE[station]
 # Actual atomic reservation: source prep decreases, private station reserve
 # owns the exact original ingredient lots and cannot be sold/transferred by UI.
 var reserve_tx:=tx("reserve");var moved:=ledger.reserve_bundle(reserve_tx,r.input_zone,reserve,r.ingredients)
 if not moved.ok:return moved
 var craft_tx:=tx("cook");var now:=elapsed_s()
 var job:Dictionary={"station":station,"recipe_id":recipe_id,"reserve_zone":reserve,"reserve_tx":reserve_tx,"tx":craft_tx,"start_game_s":now,"finish_game_s":now+int(r.duration_game_s),"energy_wh":int(r.energy_wh),"status":"running","blocked_reason":""}
 jobs[station]=job;reserved_wh+=int(r.energy_wh);return {"ok":true,"job":job.duplicate(true),"reserve_receipt":moved,"craft_not_yet_committed":true}
func progress(station:String)->Dictionary:
 if not jobs.has(station):return {"running":false,"status":"idle"}
 var j:Dictionary=jobs[station];var remaining:int=maxi(0,int(j.finish_game_s)-elapsed_s());var span:int=int(j.finish_game_s)-int(j.start_game_s)
 return {"running":true,"status":j.status,"blocked_reason":j.blocked_reason,"recipe_id":j.recipe_id,"remaining_game_s":remaining,"fraction":1.-clampf(float(remaining)/float(span),0.,1.)}
func cancel(station:String)->Dictionary:
 if not jobs.has(station):return fail("No job to return")
 var j:Dictionary=jobs[station];var r:Dictionary=recipes[j.recipe_id]
 var returned:=ledger.release_bundle(tx("return"),j.reserve_zone,r.input_zone,r.ingredients)
 if not returned.ok:
  j.status="refund-blocked";j.blocked_reason=str(returned.reason);jobs[station]=j
  return fail("Return blocked: "+str(returned.reason)+". Ingredients remain in private reserve.")
 reserved_wh-=int(j.energy_wh);jobs.erase(station);return {"ok":true,"return_receipt":returned,"cancelled_recipe":r.id}
func retry(station:String)->Dictionary:
 if not jobs.has(station):return fail("No blocked job")
 var j:Dictionary=jobs[station]
 if j.status=="refund-blocked":return cancel(station)
 if j.status!="finish-blocked":return fail("Job is already running")
 j.status="running";j.blocked_reason="";jobs[station]=j
 var records:=update()
 for record in records:
  if record.station==station:return record.result
 return fail("Job is not ready")
func update()->Array[Dictionary]:
 var new_receipts:Array[Dictionary]=[]
 for station in jobs.keys():
  var job:Dictionary=jobs[station]
  if job.status!="running" or elapsed_s()<int(job.finish_game_s):continue
  var r:Dictionary=recipes[job.recipe_id];var wh:int=int(job.energy_wh)
  var result:Dictionary=ledger.craft(job.tx,job.reserve_zone,r.output_zone,r,stamp()) if fixture_energy_wh>=wh else fail("Energy unavailable at completion")
  if result.ok:
   reserved_wh-=wh;jobs.erase(station);fixture_energy_wh-=wh;energy_used_wh+=wh
  else:
   job.status="finish-blocked";job.blocked_reason=str(result.reason);jobs[station]=job
  var record:Dictionary={"station":station,"recipe_id":r.id,"completed_game_s":elapsed_s(),"completed_local_unix":stamp(),"energy_wh":wh if result.ok else 0,"result":result.duplicate(true),"reserve_retained":not result.ok}
  if result.ok:completed.append(record)
  new_receipts.append(record)
 return new_receipts
func state()->Dictionary:
 return {"version":2,"next_tx":next_tx,"fixture_energy_wh":fixture_energy_wh,"reserved_wh":reserved_wh,"energy_used_wh":energy_used_wh,"jobs":jobs.duplicate(true),"completed":completed.duplicate(true)}
func restore(s:Dictionary)->bool:
 if int(s.get("version",0))!=2:return false
 var next:int=int(s.get("next_tx",0));var energy:int=int(s.get("fixture_energy_wh",-1));var used:int=int(s.get("energy_used_wh",-1));var reserved:int=int(s.get("reserved_wh",-1));var new_jobs:Dictionary=s.get("jobs",{});var records:Array=s.get("completed",[])
 if next<=0 or energy<0 or used<0 or reserved<0 or reserved>energy:return false
 var sum:int=0;var txs:Dictionary={}
 for station in new_jobs:
  var j:Dictionary=new_jobs[station];var id:String=j.get("recipe_id","");var t:String=j.get("tx","")
  if not recipes.has(id) or recipes[id].station!=station or not RESERVE.has(station) or t.is_empty() or txs.has(t) or ledger.transactions.has(t):return false
  if str(j.get("reserve_zone",""))!=str(RESERVE[station]) or not ledger.transactions.has(str(j.get("reserve_tx",""))) or not str(j.get("status","")) in ["running","finish-blocked","refund-blocked"]:return false
  var stock:Dictionary=ledger.stats(j.reserve_zone).quantities
  if stock.size()!=recipes[id].ingredients.size():return false
  for item_id in recipes[id].ingredients:
   if int(stock.get(item_id,0))!=int(recipes[id].ingredients[item_id]):return false
  if int(j.get("start_game_s",-1))<0 or int(j.start_game_s)>elapsed_s() or int(j.get("finish_game_s",0))-int(j.start_game_s)!=int(recipes[id].duration_game_s) or int(j.get("energy_wh",-1))!=int(recipes[id].energy_wh):return false
  sum+=int(j.energy_wh);txs[t]=true
 if sum!=reserved:return false
 for station in RESERVE:
  if not new_jobs.has(station) and not ledger.stats(RESERVE[station]).quantities.is_empty():return false
 # A saved counter must never collide with a persisted canonical tx ID.
 for tx_id in ledger.transactions:
  if str(tx_id).begins_with("kitchen:") and str(tx_id).get_slice(":",2).is_valid_int() and int(str(tx_id).get_slice(":",2))>=next:return false
 for j in new_jobs.values():
  if int(str(j.tx).get_slice(":",2))>=next:return false
 for r in records:
  if not r is Dictionary or not r.has("result") or not recipes.has(r.get("recipe_id","")):return false
 next_tx=next;fixture_energy_wh=energy;energy_used_wh=used;reserved_wh=reserved;jobs=new_jobs.duplicate(true);completed.assign(records.duplicate(true));return true
func fixture_setup(goods:SimGoodsLedgerS4,world_clock:SimWorldClockS0)->bool:
 if not goods.setup(catalog(),STORAGE,0) or not setup(goods,world_clock):return false
 # Explicit QA pantry stock, not free production action exposed to player.
 var seeds:Dictionary={"kitchen-dry":{"rice-raw":1200,"water-potable":2000,"oil":500,"salt":100},"kitchen-fridge":{"egg":12,"milk":1000,"butter":300},"bakery-rack":{"flour":2000,"sugar":500,"yeast":80,"salt":100}}
 for zone in seeds:
  for id in seeds[zone]:
   if not goods.produce("fixture:"+zone+":"+id,zone,id,int(seeds[zone][id]),stamp(),"standalone QA fixture").ok:return false
 return true
