extends Node
const Crop=preload("res://sim_crop_growth_s2.gd")
const Clock=preload("res://sim_world_clock_s0.gd")
const Ledger=preload("res://sim_goods_ledger_s4.gd")
func hours(rain:float,temp:float=27.0)->Array:
 var a:Array=[]
 for h in range(24):a.append({"rain_mm":rain/24.0,"temp_c":temp,"solar_w_m2":300.0,"relative_humidity_pct":83.0,"wind_m_s":1.2})
 return a
func _ready()->void:
 var c=Crop.new();assert(c.setup())
 var clock=Clock.new();var day:int=floori(float(clock.local_unix())/86400.)
 assert(c.sow("maize","maize_lamuru",1000,clock.local_unix(),false,[100.,100.,100.]))
 assert(c.sow("dry","maize_lamuru",1000,clock.local_unix(),false,[100.,100.,100.]))
 assert(c.sow("poor","maize_lamuru",1000,clock.local_unix(),false,[0.,0.,0.]))
 assert(c.sow("lettuce","lettuce",100,clock.local_unix(),true,[100.,100.,100.]))
 for id in c.profiles:
  if id=="maize_lamuru" or id=="lettuce":continue
  assert(c.sow(id,id,1000,clock.local_unix(),false,[100.,100.,100.]))
 var weather:Dictionary={};var irrigation:Dictionary={}
 for n in range(240):
  weather[day+n]=hours(0.0,27.0)
  var irrig:Dictionary={"maize":6500.0,"poor":6500.0,"lettuce":650.0}
  for id in c.profiles:irrig[id]=6500.0
  irrigation[day+n]=irrig
 # Actual S0 real→game conversion and explicit sleep use same receipt.
 var start:Dictionary=clock.advance_real_seconds(8640.0);assert(int(start.days_crossed)==1 and int(start.elapsed_game_ms)==86400000)
 var early:Dictionary=c.process_receipt(start,weather,irrigation);assert(early.ok and early.updates.is_empty())
 var next:Dictionary=clock.advance_game_seconds(86400.0*120.0)
 var grown:Dictionary=c.process_receipt(next,weather,irrigation);assert(grown.ok and grown.updates.size()==120*c.plots.size())
 for r in grown.updates:
  assert(absf(float(r.before)+float(r.rain)+float(r.irrigation)-float(r.runoff)-float(r.drainage)-float(r.et)-float(r.after))<1e-6)
  for j in range(3):assert(absf(float(r.before_n[j])-float(r.leach[j])-float(r.uptake[j])-float(r.after_n[j]))<1e-6)
 assert(float(c.plots.maize.dev)>float(c.plots.dry.dev) and float(c.plots.maize.product)>float(c.plots.poor.product))
 assert(c.stage("maize")=="harvestable")
 assert(c.process_receipt(next,weather,irrigation).updates.is_empty())
 var clone=Crop.new();assert(clone.setup() and clone.restore(JSON.parse_string(JSON.stringify(c.state()))))
 assert(is_equal_approx(float(clone.plots.maize.product),float(c.plots.maize.product)))
 assert(not c.harvest("maize","h1","combine",1,1000).ok)
 var actual:Dictionary=c.harvest("maize","h1","combine",3600,1000,true);assert(actual.ok and c.harvest("maize","h1","combine",3600,1000,true)==actual)
 assert(not c.harvest("maize","h2","combine",3600,1000).ok)
 var grams:int=0;var market:Dictionary={}
 for lot in actual.lots:
  grams+=int(lot.dry_g)
  if lot.tradable:market[str(lot.item_id)]=lot
 assert(grams==roundi(float(c.plots.maize.harvested)*1000.0))
 var ledger=Ledger.new();var items:Dictionary={}
 for id in market:items[id]={"unit":"g","mass_mg":1000,"volume_ul":1500,"price_basis":1000,"buy_idr":10000,"sell_idr":8000}
 var zones:Dictionary={}
 for z in ["farm","bank","shop"]:zones[z]={"capacity_mg":10000000000,"capacity_ul":10000000000}
 assert(ledger.setup(items,zones,0))
 for id in market:assert(ledger.produce(str(market[id].batch_id),"farm",id,int(market[id].qty_base),clock.local_unix(),"trusted crop receipt "+str(actual.event_id)).ok)
 var qty:int=int(market.maize_grain.qty_base)
 assert(ledger.transfer("transfer","farm","bank","maize_grain",qty).ok)
 assert(ledger.sell("sale","bank","shop","maize_grain",1000).ok and ledger.cash_idr==8000)
 assert(ledger.stock("bank","maize_grain")==qty-1000 and ledger.stock("shop","maize_grain")==1000)
 assert(not ledger.sell("sale2","bank","shop","maize_grain",qty).ok)
 var ex:Dictionary=clock.advance_game_seconds(86400.0*95.0);assert(c.process_receipt(ex,weather,irrigation).ok)
 for id in c.profiles:
  if id=="maize_lamuru" or id=="lettuce":continue
  var p:Dictionary=c.profiles[id]
  for pick in range(int(p.picks) if p.mode=="picking" else 1):
   var h:Dictionary=c.harvest(id,id+str(pick),str(p.harvest_method[0]),3600,1000)
   assert(h.ok,"profile failed "+id)
  var q:Dictionary=c.plots[id]
  assert(absf(float(q.produced)-float(q.harvested)-float(q.product)-float(q.residue))<1e-6)
 var f:Dictionary=c.harvest("odot","odot_duplicate","mower",3600,1000);assert(not f.ok)
 assert(c.harvest("lettuce","lettuce1","manual",3600,100).ok)
 print("S2_CROP_ACTUAL_HEADLESS_PASS ",{"source_profiles":c.profiles.size(),"processed_daily_updates":grown.updates.size(),"S0_real_ms":start.elapsed_game_ms,"S0_sleep_days":next.days_crossed,"mass_dry_g":grams,"market_wet_g":qty,"sale_idr":ledger.cash_idr,"water_nutrient_balances":true,"duplicate_receipt_rejected":true,"save_roundtrip":true,"all_profile_harvested":true})
 get_tree().quit()
