extends RefCounted
class_name SimLivestockSchemaS5
## Source-informed adult placeholder parameters, NOT a veterinary ration.
const PROFILES:Dictionary={
 "cow":{"count":10,"dm_day_g":15000,"nonproductive_dm_day_g":10000,"water_day_ml":60000,"ration":"ration-dairy","milk_potential_ml":9000,"heat_c":28.0},
 "dorper":{"count":24,"dm_day_g":1375,"nonproductive_dm_day_g":1375,"water_day_ml":5000,"ration":"ration-sheep","milk_potential_ml":0,"heat_c":30.0},
 "hen":{"count":100,"dm_day_g":96,"nonproductive_dm_day_g":96,"water_day_ml":300,"ration":"ration-hen","milk_potential_ml":0,"heat_c":29.0},
 "duck":{"count":50,"dm_day_g":119,"nonproductive_dm_day_g":119,"water_day_ml":600,"ration":"ration-duck","milk_potential_ml":0,"heat_c":29.0},
 "goose":{"count":20,"dm_day_g":220,"nonproductive_dm_day_g":220,"water_day_ml":900,"ration":"ration-goose","milk_potential_ml":0,"heat_c":29.0},
 "turkey":{"count":2,"dm_day_g":200,"nonproductive_dm_day_g":200,"water_day_ml":600,"ration":"ration-turkey","milk_potential_ml":0,"heat_c":29.0}
}
# Species eggs are independent livestock goods. Maturity, lay credit,
# mass, volume and prices below are simulation tuning placeholders, NOT
# measured productivity curves, veterinary guidance or market quotes.
# Hen uses existing S5/Kitchen egg item and unchanged productivity tuning.
const EGG_PROFILES:Dictionary={
 "hen":{"item":"egg","maturity_days":180,"lay_credit_per_day":.78},
 "duck":{"item":"duck-egg","maturity_days":180,"lay_credit_per_day":.65,"label":"Duck egg","mass_mg":70000,"volume_ul":72000,"buy_idr":3500,"sell_idr":2500},
 "goose":{"item":"goose-egg","maturity_days":300,"lay_credit_per_day":.20,"label":"Goose egg","mass_mg":140000,"volume_ul":145000,"buy_idr":7000,"sell_idr":4500},
 "turkey":{"item":"turkey-egg","maturity_days":210,"lay_credit_per_day":.35,"label":"Turkey egg","mass_mg":80000,"volume_ul":82000,"buy_idr":4500,"sell_idr":3000}
}
static func egg_item(species:String)->String:
 return str(EGG_PROFILES.get(species,{}).get("item",""))
static func species_for_product(item:String)->String:
 if item=="milk-raw":return "cow"
 for sp in EGG_PROFILES:
  if EGG_PROFILES[sp].item==item:return sp
 return ""
const WATER_ZONE="livestock-water-utility"
const OUTPUT_ZONE="livestock-output"
const WATER_ITEM="water-potable"
static func trough(species:String)->String:return "livestock-trough-"+species
static func extend_catalog(base:Dictionary)->Dictionary:
 var out:Dictionary=base.duplicate(true)
 for key in PROFILES:
  var id:String=PROFILES[key].ration
  out[id]={"label":key.capitalize()+" complete verified ration","category":"Livestock ration","unit":"g","mass_mg":1000,"volume_ul":2500,"price_basis":1000,"buy_idr":0,"sell_idr":0,"buy_allowed":false,"sale_allowed":false}
 out["milk-raw"]={"label":"Raw milk - cooling/processing needed","category":"Livestock produce","unit":"ml","mass_mg":1030,"volume_ul":1000,"price_basis":1000,"buy_idr":0,"sell_idr":0,"buy_allowed":false,"sale_allowed":false}
 for species in EGG_PROFILES:
  if species=="hen":continue
  var e:Dictionary=EGG_PROFILES[species]
  # Sale only; no newly invented starter merchant stock or prefab food.
  out[e.item]={"label":e.label,"category":"Livestock produce","unit":"count","mass_mg":e.mass_mg,"volume_ul":e.volume_ul,"price_basis":1,"buy_idr":e.buy_idr,"sell_idr":e.sell_idr,"buy_allowed":false,"sale_allowed":true}
 return out
static func extend_zones(base:Dictionary)->Dictionary:
 var out:Dictionary=base.duplicate(true)
 out[WATER_ZONE]={"label":"Livestock drinking-water utility","capacity_mg":5000000000,"capacity_ul":5000000000}
 out[OUTPUT_ZONE]={"label":"Livestock collection holding (QA capacity)","capacity_mg":100000000,"capacity_ul":120000000}
 for key in PROFILES:
  var name:String=trough(key)
  var p:Dictionary=PROFILES[key]
  # Species-specific capacity; operational plumbing/load/real dimensions need
  # local calibration. Private zones, not inventory goods available for sale.
  var total_mass:int=roundi(float(p.count)*(float(p.dm_day_g)*4.0+float(p.water_day_ml))*3000.)
  out[name]={"label":key.capitalize()+" feeding/drinking station buffer","capacity_mg":total_mass,"capacity_ul":total_mass*3,"private_station":true}
 return out
