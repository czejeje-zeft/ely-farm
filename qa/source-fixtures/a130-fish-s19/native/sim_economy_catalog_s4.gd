extends RefCounted
class_name SimEconomyCatalogS4
## One economy schema shared by field, physical kitchen, shop and needs.
## Gameplay calibration only: no claim about actual retail prices,
## agronomic costs, actual local volumes, or final farm storage capacity.
const Kitchen=preload("res://sim_kitchen_jobs_s4.gd")
const Crop=preload("res://sim_crop_growth_s2.gd")
const Ledger=preload("res://sim_goods_ledger_s4.gd")
const INITIAL_CASH:int=2500000
const FARM_ZONES:Dictionary={
 "farm":{"label":"Harvest dispatch","capacity_mg":1000000000,"capacity_ul":2500000000},
 "field-maize-159-118":{"label":"Maize field collection crate","capacity_mg":50000000,"capacity_ul":120000000},
 "feedbank":{"label":"Feed bank","capacity_mg":90000000000,"capacity_ul":180000000000},
 "seedbank":{"label":"Seed bank","capacity_mg":1000000000,"capacity_ul":1800000000},
 "shop":{"label":"External merchant","capacity_mg":20000000000,"capacity_ul":30000000000},
 "tool-store":{"label":"Tool storage","capacity_mg":120000000,"capacity_ul":250000000}
}
const STARTER_MARKET:Dictionary={
 "rice-raw":20000,"water-potable":20000,"egg":120,"oil":10000,"salt":5000,
 "flour":20000,"milk":10000,"butter":4000,"sugar":10000,"yeast":500,
 "maize_grain_seed":1000,"rice_grain_seed":2000,"soybean_seed":1500,
 "sweet_potato_seed":1000,"red_chili_seed":100,"fresh_buncis_seed":500,
 "pumpkin_seed":200,"tomato_seed":100,"lettuce_seed":100,
 "odot_fresh_seed":1000,"indigofera_fresh_seed":500,
 "hand-trowel":4,"hoe":4,"sickle":4,"watering-can":4,"bucket":4,"spade":4,
 "fish-feed-omnivore":20000,"fish-feed-carnivore":20000
}
static func definition(label:String,category:String,unit:String,mass:int,volume:int,basis:int,buy:int,sell:int,can_buy:bool=true,can_sell:bool=true)->Dictionary:
 return {"label":label,"category":category,"unit":unit,"mass_mg":mass,"volume_ul":volume,"price_basis":basis,"buy_idr":buy,"sell_idr":sell,"buy_allowed":can_buy,"sale_allowed":can_sell}
static func catalog()->Dictionary:
 var k=Kitchen.new()
 var out:Dictionary=k.catalog()
 for id in out:
  var d:Dictionary=out[id];d["label"]=str(id).replace("-"," ").capitalize();d["category"]="Kitchen"
  if id in ["mixed-dough","proofed-dough","cooked-rice","omelette","bread-roll","cooked-maize"]:d["buy_allowed"]=false
  if id in ["mixed-dough","proofed-dough","water-potable"]:d["sale_allowed"]=false
 var c=Crop.new();assert(c.setup())
 var prices:Dictionary={"rice_grain":6500,"maize_grain":5000,"soybean":9000,"odot_fresh":700,"indigofera_fresh":1600,"sweet_potato":5000,"red_chili":25000,"fresh_buncis":9000,"pumpkin":6000,"tomato":7000,"lettuce":10000}
 for id in c.profiles:
  var p:Dictionary=c.profiles[id];var product:String=p.product;var residue:String=p.residue
  var price:int=prices[product]
  out[product]=definition(product.replace("_"," ").capitalize(),"Farm produce","g",1000,1500,1000,price*2,price,true,true)
  out[residue]=definition(residue.replace("_"," ").capitalize(),"Feed & residue","g",1000,4500,1000,1000,500,false,true)
  out[product+"_seed"]=definition(product.replace("_"," ").capitalize()+" propagation stock","Propagation","g",1000,1500,1000,18000,0,true,false)
 for id in ["hand-trowel","hoe","sickle","watering-can","bucket","spade"]:
  var weight:int=1000000 if id in ["hoe","spade"] else 500000
  out[id]=definition(str(id).replace("-"," ").capitalize(),"Tools","count",weight,2000000,1,35000,15000,true,true)
 # Finite external sample feed packages, not local aquaculture yield.
 out["fish-feed-omnivore"]=definition("Omnivore fish pilot feed","Feed & residue","g",1000,2000,1000,15000,0,true,false)
 out["fish-feed-carnivore"]=definition("Carnivore fish pilot feed","Feed & residue","g",1000,2000,1000,22000,0,true,false)
 return out
static func zones()->Dictionary:
 var out:Dictionary=Kitchen.STORAGE.duplicate(true)
 out.merge(FARM_ZONES,true)
 out["meal-reserve"]={"label":"Reserved meal","capacity_mg":3000000,"capacity_ul":6000000,"private_station":true}
 return out
static func bootstrap_new_game(ledger:Ledger,stamp:int)->bool:
 if not ledger.transactions.is_empty() or ledger.cash_idr!=INITIAL_CASH:return false
 # Finite merchant stock and explicit opening landowner stock. No invented
 # harvested material, cooked food, livestock output or daily replenishment.
 var before=ledger.state()
 for item in STARTER_MARKET:
  if not ledger.produce("opening-merchant:"+item,"shop",item,STARTER_MARKET[item],stamp,"opening merchant stock").ok:
   assert(ledger.restore(before));return false
 if not ledger.produce("opening-seed:maize","seedbank","maize_grain_seed",200,stamp,"opening landowner propagation stock").ok:
  assert(ledger.restore(before));return false
 return true
