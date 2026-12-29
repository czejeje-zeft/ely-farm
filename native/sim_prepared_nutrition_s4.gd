extends RefCounted
# S4 prepared-food nutrition from actual canonical ledger craft receipt
# ingredients/yield and transferred lot provenance, not generic meal icons.
# USDA FoodData Central SR Legacy representative nutrient values /100g edible.
# Physical grams from exact S4 catalog mass_mg/base unit; no second stock.
const RAW:Dictionary={
 "maize_grain":{"kcal":365.,"protein_g":9.4,"carb_g":74.3,"fat_g":4.7},
 "rice-raw":{"kcal":365.,"protein_g":7.13,"carb_g":80.,"fat_g":.66},
 "egg":{"kcal":143.,"protein_g":12.6,"carb_g":.72,"fat_g":9.51},
 "oil":{"kcal":884.,"protein_g":0.,"carb_g":0.,"fat_g":100.},
 "flour":{"kcal":364.,"protein_g":10.3,"carb_g":76.3,"fat_g":.98},
 "milk":{"kcal":61.,"protein_g":3.15,"carb_g":4.8,"fat_g":3.25},
 "butter":{"kcal":717.,"protein_g":.85,"carb_g":.06,"fat_g":81.1},
 "sugar":{"kcal":387.,"protein_g":0.,"carb_g":100.,"fat_g":0.},
 "yeast":{"kcal":325.,"protein_g":40.4,"carb_g":41.2,"fat_g":7.61},
 "salt":{"kcal":0.,"protein_g":0.,"carb_g":0.,"fat_g":0.},
 "water-potable":{"kcal":0.,"protein_g":0.,"carb_g":0.,"fat_g":0.}
}
const EDIBLE_PREPARED:Array[String]=["cooked-rice","omelette","bread-roll","cooked-maize"]
static func empty_total()->Dictionary:return {"kcal":0.,"protein_g":0.,"carb_g":0.,"fat_g":0.}
static func add_scaled(total:Dictionary,other:Dictionary,scale:float=1.)->void:
 for key in total:total[key]+=float(other[key])*scale
static func fail(reason:String)->Dictionary:return {"ok":false,"reason":reason}
static func int_ok(v:Variant,lo:int=1,hi:int=1000000000)->bool:
 return (v is int or v is float) and is_finite(float(v)) and floorf(float(v))==float(v) and float(v)>=float(lo) and float(v)<=float(hi)
static func batch_nutrition(goods:SimGoodsLedgerS4,batch:Dictionary,depth:int=0,seen:Dictionary={})->Dictionary:
 if depth>24:return fail("nutrient lineage too deep")
 var item:String=str(batch.get("item_id",""));var qty:Variant=batch.get("qty_base");var lot:String=str(batch.get("lot_id",""))
 if not goods.catalog.has(item) or not int_ok(qty) or lot.is_empty() or seen.has(lot):return fail("invalid nutrient batch or lineage cycle")
 var catalog:Dictionary=goods.catalog[item];var grams:float=float(int(qty))*float(catalog.mass_mg)/1000.
 if RAW.has(item):
  # Crop receipt includes exact dry matter when known. Nutrient model is
  # illustrative dry-grain composition at 86% DM; preserve actual wet mass.
  var edible_basis:float=grams
  if item=="maize_grain" and batch.has("dry_g"):
   if not int_ok(batch.dry_g,0,int(qty)):return fail("invalid crop dry mass")
   edible_basis=float(batch.dry_g)/.86
  var raw:=empty_total();add_scaled(raw,RAW[item],edible_basis/100.);return {"ok":true,"nutrition":raw,"grams":grams,"actual_source_item":item,"lot_id":lot}
 # Prepared source must trace to an actual committed craft. Every transfer
 # (including reserve/refund) retains the corresponding moved batch receipt.
 var split:int=lot.rfind(":");if split<1:return fail("invalid prepared lot transaction id")
 var tx:String=lot.substr(0,split);var suffix:String=lot.substr(split+1);if not suffix.is_valid_int():return fail("invalid prepared lot index")
 var index:int=int(suffix);var receipt:Variant=goods.transactions.get(tx,{})
 if not receipt is Dictionary or not bool(receipt.get("ok",false)) or receipt.get("transaction_id","")!=tx or not receipt.get("details") is Dictionary:return fail("missing actual prepared lot receipt")
 var details:Dictionary=receipt.details;var branch:Dictionary=seen.duplicate();branch[lot]=true
 if receipt.kind=="craft":
  if index!=0 or details.get("output_item","")!=item or not int_ok(details.get("output_qty")) or int(qty)>int(details.output_qty) or batch.get("source","")!="recipe:"+str(details.get("recipe","")) or not details.get("consumed") is Array or details.consumed.is_empty():return fail("invalid actual craft output provenance")
  var total:=empty_total();var input_mass:float=0.;var ingredients:Dictionary={};var traces:Array=[]
  for input in details.consumed:
   if not input is Dictionary:return fail("invalid actual craft input lot")
   var part:Dictionary=batch_nutrition(goods,input,depth+1,branch);if not part.ok:return part
   add_scaled(total,part.nutrition);input_mass+=float(part.grams);ingredients[input.item_id]=int(ingredients.get(input.item_id,0))+int(input.qty_base);traces.append({"lot_id":input.lot_id,"item_id":input.item_id,"qty_base":input.qty_base,"nutrition":part.nutrition})
  var output_mass:float=float(int(details.output_qty))*float(catalog.mass_mg)/1000.
  # Current recipe set may lose water during cooking, not create mass.
  # Preserve game macro-energy assumption as input composition proportional
  # to edible output; no lab claim for nutrient retention or fermentation.
  if input_mass<=0. or output_mass>input_mass+1.:return fail("craft output mass exceeds actual inputs")
  var portion:=empty_total();add_scaled(portion,total,float(qty)/float(details.output_qty));return {"ok":true,"nutrition":portion,"grams":grams,"recipe_id":details.recipe,"actual_craft_tx":tx,"actual_craft_ingredients":ingredients,"actual_craft_output_qty":details.output_qty,"actual_craft_input_mass_g":input_mass,"actual_craft_output_mass_g":output_mass,"input_traces":traces}
 if receipt.kind in ["transfer","transfer_bundle","buy","sell"]:
  var batches:Variant=details.get("batches",[])
  if not batches is Array or index<0 or index>=batches.size():return fail("prepared transfer missing exact batch lineage")
  var prior:Variant=batches[index]
  if not prior is Dictionary or prior.get("item_id","")!=item or prior.get("source","")!=batch.get("source","") or not int_ok(prior.get("qty_base")) or int(qty)>int(prior.qty_base):return fail("inconsistent prepared transfer lineage")
  var portion:Dictionary=prior.duplicate(true);portion.qty_base=int(qty);return batch_nutrition(goods,portion,depth+1,branch)
 return fail("prepared item did not come from actual kitchen craft")
static func nutrition_for_meal_batches(goods:SimGoodsLedgerS4,batches:Array,items:Dictionary)->Dictionary:
 if items.is_empty() or batches.is_empty():return fail("empty prepared meal")
 var total:=empty_total();var count:Dictionary={};var gram_total:float=0.;var proofs:Array=[]
 for b in batches:
  if not b is Dictionary or str(b.get("item_id","")) not in EDIBLE_PREPARED:return fail("meal requires actual edible prepared output")
  var r:Dictionary=batch_nutrition(goods,b);if not r.ok:return r
  add_scaled(total,r.nutrition);gram_total+=float(r.grams);count[b.item_id]=int(count.get(b.item_id,0))+int(b.qty_base);proofs.append(r)
 if count.size()!=items.size():return fail("meal item receipt mismatch")
 for key in items:
  if not int_ok(items[key]) or int(count.get(key,0))!=int(items[key]):return fail("meal quantity receipt mismatch")
 return {"ok":true,"nutrition":total,"edible_weight_g":gram_total,"actual_items":count,"actual_craft_proofs":proofs}
static func preview_from_zone(goods:SimGoodsLedgerS4,zone:String,items:Dictionary)->Dictionary:
 # Read-only exact FIFO preview. Actual reserve receipt is revalidated before
 # action begins; no local inventory ownership and no goods mutation.
 if not goods.zones.has(zone) or items.is_empty():return fail("invalid meal source zone")
 var batches:Array=goods.lots[zone].duplicate(true);batches.sort_custom(func(a,b):return int(a.created_game_s)<int(b.created_game_s) or (int(a.created_game_s)==int(b.created_game_s) and str(a.lot_id)<str(b.lot_id)))
 var moved:Array=[];var keys:Array=items.keys();keys.sort()
 for item in keys:
  if str(item) not in EDIBLE_PREPARED or not int_ok(items[item]):return fail("invalid prepared item/quantity")
  var remain:int=int(items[item])
  for b in batches:
   if remain<=0 or b.item_id!=item:continue
   var copy:Dictionary=b.duplicate(true);var take:int=mini(remain,int(b.qty_base));copy.qty_base=take;remain-=take;moved.append(copy)
  if remain>0:return fail("insufficient actual prepared stock")
 return nutrition_for_meal_batches(goods,moved,items)
