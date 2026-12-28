extends Node
const Ledger=preload("res://sim_goods_ledger_s4.gd")
func _ready()->void:
 # Fixture prices and capacities only: not a claim of real Indonesian prices.
 var items:Dictionary={
 "rice":{"unit":"g","mass_mg":1000,"volume_ul":1400,"price_basis":1000,"buy_idr":14000,"sell_idr":11000},
 "egg":{"unit":"count","mass_mg":60000,"volume_ul":65000,"price_basis":1,"buy_idr":2500,"sell_idr":2000},
 "meal":{"unit":"count","mass_mg":300000,"volume_ul":350000,"price_basis":1,"buy_idr":15000,"sell_idr":12000},
 "seed":{"unit":"g","mass_mg":1000,"volume_ul":1400,"price_basis":1000,"buy_idr":12000,"sell_idr":9000},
 "maize":{"unit":"g","mass_mg":1000,"volume_ul":1300,"price_basis":1000,"buy_idr":10000,"sell_idr":8000}
 }
 var zones:Dictionary={}
 for z in ["farm","lumbung","kitchen","shop","meal_tray","prep_reserved"]:zones[z]={"capacity_mg":20000000,"capacity_ul":30000000}
 zones["tiny"]={"capacity_mg":100,"capacity_ul":100}
 zones["prep_reserved"]["private_station"]=true
 var l=Ledger.new();assert(l.setup(items,zones,100000))
 assert(l.produce("harvest1","farm","rice",5000,1,"field-fixture").ok)
 assert(not l.produce("harvest1","farm","rice",5000,1,"field-fixture").ok and l.stock("farm","rice")==5000)
 var move:Dictionary=l.transfer("move1","farm","lumbung","rice",3000)
 assert(move.ok and move.details.batches[0].lot_id=="harvest1:0" and move.details.batches[0].source=="field-fixture" and l.stock("farm","rice")==2000 and l.stock("lumbung","rice")==3000)
 var before:Dictionary=l.state();assert(not l.produce("overflow","farm","rice",1000000000000,2,"fixture-overflow").ok and l.state()==before);assert(not l.transfer("too-big","farm","tiny","rice",1).ok and l.state()==before)
 var sale:Dictionary=l.sell("sale1","farm","shop","rice",1000);assert(sale.ok and sale.details.total_idr==11000 and l.cash_idr==111000)
 assert(l.stock("farm","rice")==1000 and l.stock("shop","rice")==1000)
 assert(l.produce("restock-eggs","shop","egg",10,2,"merchant-fixture").ok)
 var buy:Dictionary=l.buy("buy1","shop","kitchen","rice",500);assert(buy.ok and buy.details.total_idr==7000 and l.cash_idr==104000)
 assert(l.buy("buy2","shop","kitchen","egg",2).ok and l.cash_idr==99000)
 before=l.state();assert(not l.buy("bad-buy","shop","kitchen","rice",9999999).ok and l.state()==before)
 before=l.state();assert(not l.sell("bad-sale","farm","shop","rice",9999).ok and l.state()==before)
 before=l.state();assert(not l.transfer_bundle("bad-bundle","kitchen","prep_reserved",{"rice":250,"egg":99}).ok and l.state()==before)
 assert(l.transfer_bundle("reserve-meal","kitchen","prep_reserved",{"rice":250,"egg":1}).ok)
 assert(l.stock("prep_reserved","rice")==250 and l.stock("kitchen","rice")==250)
 before=l.state();assert(not l.sell("reserved-sale","prep_reserved","shop","rice",10).ok and l.state()==before)
 assert(not l.snapshot().zones.has("prep_reserved") and l.snapshot(true).zones.has("prep_reserved"))
 assert(not l.transfer_bundle("reserve-meal","kitchen","prep_reserved",{"rice":250,"egg":1}).ok)
 assert(l.transfer_bundle("refund-meal","prep_reserved","kitchen",{"rice":250,"egg":1}).ok and l.stock("kitchen","rice")==500)
 assert(l.transfer_bundle("reserve-meal-2","kitchen","prep_reserved",{"rice":250,"egg":1}).ok)
 var craft:Dictionary=l.craft("cook1","prep_reserved","meal_tray",{"id":"fixture-rice-egg","ingredients":{"rice":250,"egg":1},"output_item":"meal","output_qty":1},100)
 assert(craft.ok and l.stock("kitchen","rice")==250 and l.stock("kitchen","egg")==1 and l.stock("meal_tray","meal")==1)
 before=l.state();assert(not l.craft("cook1","kitchen","meal_tray",{"id":"fixture-rice-egg","ingredients":{"rice":250,"egg":1},"output_item":"meal","output_qty":1},101).ok and l.state()==before)
 assert(l.reserve_bundle("meal-reserve","meal_tray","prep_reserved",{"meal":1}).ok)
 before=l.state();assert(not l.consume_bundle("partial-meal","prep_reserved",{"meal":1,"egg":1},"fixture meal").ok and l.state()==before)
 assert(l.release_bundle("meal-refund","prep_reserved","meal_tray",{"meal":1}).ok)
 assert(l.reserve_bundle("meal-reserve-2","meal_tray","prep_reserved",{"meal":1}).ok)
 assert(l.consume_bundle("eat1","prep_reserved",{"meal":1},"player meal").ok and l.stock("prep_reserved","meal")==0)
 assert(not l.consume_bundle("eat1","prep_reserved",{"meal":1},"player meal").ok)
 assert(l.stock("farm","rice")+l.stock("lumbung","rice")+l.stock("kitchen","rice")+l.stock("shop","rice")==4750)
 var c=Ledger.new();assert(c.setup(items,zones,0) and c.restore(JSON.parse_string(JSON.stringify(l.state()))));assert(c.cash_idr==99000 and c.stock("lumbung","rice")==3000 and c.stock("kitchen","egg")==1)
 assert(c.produce_bundle("harvest-maize","farm",[{"item_id":"maize","qty_base":1001,"dry_g":701,"tradable":true},{"item_id":"seed","qty_base":100,"dry_g":80,"tradable":false}],200,"crop:fixture").ok)
 assert(c.stats("farm").known_dry_g.maize==701 and c.stats("farm").known_dry_g.seed==80)
 assert(c.transfer("split-maize","farm","lumbung","maize",501).ok)
 assert(int(c.stats("farm").known_dry_g.maize)+int(c.stats("lumbung").known_dry_g.maize)==701)
 var before_seed_sale:Dictionary=c.state();assert(not c.sell("bad-seed-sale","farm","shop","seed",10).ok and c.state()==before_seed_sale)
 var original:Dictionary=c.state();var corrupt:Dictionary=c.state();corrupt.cash_idr=-1;assert(not c.restore(corrupt) and c.state()==original)
 print("S4_GOODS_LEDGER_ACTUAL_PASS ",{"fixture_prices":true,"actual_cash_idr":c.cash_idr,"harvest_stock":5000,"rice_consumed_cooking":250,"remaining_rice":4750,"transactions":c.transactions.size(),"duplicate_prevented":true,"capacity_and_funds_rejected":true,"sale_and_buy_atomic":true,"bundle_reserve_refund_atomic":true,"private_station_not_shop_stock":true,"consume_bundle_atomic":true,"single_transfer_lineage_preserved":true,"harvest_dry_mass_conserved":true,"seed_nontradeable":true,"recipe_and_meal_atomic":true,"save_roundtrip":true})
 get_tree().quit()
