extends Node
const Catalog=preload("res://sim_economy_catalog_s4.gd")
const Ledger=preload("res://sim_goods_ledger_s4.gd")
const Crop=preload("res://sim_crop_growth_s2.gd")
func _ready()->void:
 var c=Crop.new();assert(c.setup())
 var l=Ledger.new();assert(l.setup(Catalog.catalog(),Catalog.zones(),Catalog.INITIAL_CASH))
 assert(Catalog.bootstrap_new_game(l,1) and not Catalog.bootstrap_new_game(l,1))
 for id in c.profiles:
  var p:Dictionary=c.profiles[id]
  assert(l.catalog.has(p.product) and l.catalog.has(p.residue) and l.catalog.has(str(p.product)+"_seed"))
 assert(l.stats("farm").quantities.is_empty() and l.stats("feedbank").quantities.is_empty())
 assert(not l.sell("seed-sale","seedbank","shop","maize_grain_seed",10).ok)
 assert(l.buy("seed-buy","shop","seedbank","maize_grain_seed",100).ok)
 assert(l.stock("shop","maize_grain_seed")==900 and l.stock("seedbank","maize_grain_seed")==300)
 assert(l.buy("groceries","shop","kitchen-dry","rice-raw",1000).ok)
 var prior=l.cash_idr
 assert(l.produce_bundle("actual-crop-test","farm",[{"item_id":"maize_grain","qty_base":2500,"dry_g":2000,"tradable":true}],2,"crop:qa-fixture").ok)
 assert(l.sell("farm-output","farm","shop","maize_grain",1000).ok)
 assert(l.cash_idr==prior+5000 and l.stock("farm","maize_grain")==1500 and l.stock("shop","maize_grain")==1000)
 assert(l.stats("farm").known_dry_g.maize_grain==1200 and l.stats("shop").known_dry_g.maize_grain==800)
 var restored=Ledger.new();assert(restored.setup(Catalog.catalog(),Catalog.zones(),0) and restored.restore(JSON.parse_string(JSON.stringify(l.state()))))
 assert(restored.cash_idr==l.cash_idr and not restored.sell("farm-output","farm","shop","maize_grain",1000).ok)
 print("S4_CANONICAL_ECONOMY_ACTUAL_PASS ",{"catalog_items":l.catalog.size(),"crop_types":c.profiles.size(),"finite_opening_market":true,"initial_farm_stock_zero":true,"seeds_not_saleable":true,"sale_cash":5000,"dry_mass_preserved":true,"saved_transaction_replay_denied":true,"prices_gameplay_calibration":true})
 get_tree().quit()
