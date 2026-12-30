extends "res://qa_fish_s18.gd"
const Model=preload("res://fish_growth_water_s19.gd")
func eq_state(a:Dictionary,b:Dictionary)->bool:
 return JSON.parse_string(JSON.stringify(a))==JSON.parse_string(JSON.stringify(b))
func assert_conservation(report:Dictionary)->void:
 assert(report.model_only and not report.biological_accuracy_claimed and not report.harvest_enabled)
 assert(report.cells.size()==5)
 for id in report.cells:
  var row:Dictionary=report.cells[id]
  assert(row.sample_count==12 and row.species==id and Model.new().conserved(row))
  assert(row.modeled_biomass_mg>=row.modeled_initial_biomass_mg)
func advance_and_apply(climate:Climate,runtime:Runtime,minutes:float)->void:
 climate.advance_minutes(minutes)
 assert(runtime.consume_receipt(climate.last_receipt).ok)
func snapshot_rt()->Dictionary:
 return JSON.parse_string(JSON.stringify({"runtime":rt.state(),"climate":c.state(),"inventory":rt.tool_inventory_state(),"fish":school.state()}))
func clone_rt(snapshot:Dictionary)->Dictionary:
 var other_c:=Climate.new();assert(other_c.initialize(snapshot.climate))
 var other:=Runtime.new();assert(other.initialize(other_c,snapshot.runtime) and other.bind_tool_inventory(inventory(),snapshot.inventory))
 var a:=FishFeedAuthorityS18.new();assert(a.bind(other.director.goods,other_c.clock))
 return {"climate":other_c,"runtime":other,"authority":a}
func run()->void:
 c=Climate.new();assert(c.initialize({"version":1,"absolute_minute":390.,"seed":149217}))
 rt=Runtime.new();assert(rt.initialize(c) and rt.bind_tool_inventory(inventory()))
 var g=rt.director.goods;source();assert(school.fish.size()==60 and rt.state().version==5)
 await get_tree().physics_frame
 install_shop();buy("fish-feed-omnivore",1000);buy("fish-feed-carnivore",1000)
 var a:FishFeedAuthorityS18=binding.authority
 var init:Dictionary=a.growth_report()
 assert_conservation(init)
 assert(init.closed_calendar_days==0)
 for id in FishFeedAuthorityS18.PROFILES:
  assert(press_actual(id))
  var row:Dictionary=a.growth_report(false).cells[id]
  assert(row.closed_offered_mg==0 and row.modeled_intake_mg==0 and row.growth_mg==0 and row.pending_today_offered_mg==int(FishFeedAuthorityS18.PROFILES[id].g)*1000)
  assert(row.modeled_biomass_mg==init.cells[id].modeled_biomass_mg and row.water_quality_index_pm==1000)
  assert(stations[id].prompt().contains("feed pending day close"))
 var pending:Dictionary=a.growth_report();assert_conservation(pending)
 assert(pending.cells.sepat.pending_today_offered_mg==24000 and pending.cells.gurame.pending_today_offered_mg==30000)
 var saved:Dictionary=snapshot_rt()
 var coarse:Dictionary=clone_rt(saved)
 assert(eq_state(coarse.authority.growth_report(),pending))
 var original_g:Dictionary=g.state()
 # Same realized day using 1049 minutes plus exactly 6 real seconds (1:10).
 # No growth until actual midnight boundary is crossed.
 advance_and_apply(c,rt,1049.)
 assert(c.clock.clock_label()=="23:59" and eq_state(a.growth_report(),pending))
 c.advance(6.);assert(rt.consume_receipt(c.last_receipt).ok)
 assert(c.clock.clock_label()=="00:00" and c.last_receipt.elapsed_game_ms==60000)
 advance_and_apply(coarse.climate,coarse.runtime,1050.)
 var full:Dictionary=a.growth_report()
 var coarse_report:Dictionary=coarse.authority.growth_report()
 assert(eq_state(full,coarse_report) and full.closed_calendar_days==1)
 assert_conservation(full)
 # Explicit independent integer witness for sepat model, not a real feed rate.
 var sepat:Dictionary=full.cells.sepat
 assert(sepat.closed_offered_mg==24000 and sepat.modeled_intake_mg==9072 and sepat.uneaten_mg==14928 and sepat.growth_mg==2993 and sepat.metabolic_mg==6079 and sepat.pollution_load_mg==17359 and sepat.nonpolluting_export_mg==3648 and sepat.water_quality_index_pm==306)
 for id in full.cells:
  assert(full.cells[id].growth_mg>0 and full.cells[id].pending_today_offered_mg==0)
 assert(full.cells.lele.modeled_intake_mg!=full.cells.gabus.modeled_intake_mg)
 assert(g.state()==original_g,"growth read does not touch source inventory or money")
 var day_one:Dictionary=snapshot_rt()
 var resumed:Dictionary=clone_rt(day_one)
 assert(eq_state(resumed.authority.growth_report(),full))
 assert(school.restore(day_one.fish) and school.valid() and school.feed_stock_g==20000 and school.consumed_g==0)
 assert(press_actual("sepat"))
 var second_pending:Dictionary=a.growth_report()
 assert(second_pending.cells.sepat.pending_today_offered_mg==24000 and second_pending.cells.sepat.growth_mg==sepat.growth_mg)
 assert(not press_actual("sepat"))
 # Only the sepat cell gets a second feeding receipt; others gain no biomass.
 advance_and_apply(c,rt,1440.)
 var second:Dictionary=a.growth_report();assert_conservation(second)
 assert(second.closed_calendar_days==2 and second.cells.sepat.closed_offered_mg==48000 and second.cells.sepat.growth_mg>sepat.growth_mg)
 for id in ["lele","gabus","gurame","nila"]:
  assert(second.cells[id].growth_mg==full.cells[id].growth_mg and second.cells[id].pollution_load_mg<full.cells[id].pollution_load_mg and second.cells[id].water_quality_index_pm>full.cells[id].water_quality_index_pm)
 var second_save:Dictionary=snapshot_rt()
 var split:Dictionary=clone_rt(second_save)
 # Seven-day single jump vs seven one-day jumps, same calendar-derived model.
 advance_and_apply(c,rt,7.*1440.)
 for _i in range(7):advance_and_apply(split.climate,split.runtime,1440.)
 var final_report:Dictionary=a.growth_report()
 assert_conservation(final_report)
 assert(eq_state(final_report,split.authority.growth_report()))
 for id in final_report.cells:
  assert(final_report.cells[id].growth_mg==second.cells[id].growth_mg and final_report.cells[id].pollution_load_mg<=second.cells[id].pollution_load_mg)
 assert(binding.save_safe())
 var s:Dictionary=snapshot_rt()
 var restored:Dictionary=clone_rt(s)
 assert(eq_state(restored.authority.growth_report(),final_report))
 # Cached UI/model projection cannot be mutated via caller returned dictionary.
 var damaged:Dictionary=a.growth_report(false);damaged.cells.sepat.growth_mg=-99
 assert(eq_state(a.growth_report(false),final_report))
 # Generic ledger accepts a semantically forged fish quantity; fresh model must reject.
 var bad:Dictionary=s.runtime.director.goods.duplicate(true)
 var forged_tx:String=a.tx_id("sepat",int(final_report.start_day))
 bad.transactions[forged_tx].details.qty_base=25
 assert(restored.runtime.director.goods.restore(bad))
 assert(restored.authority.growth_report(true).is_empty())
 var unbound:=FishFeedAuthorityS18.new()
 assert(not unbound.bind(restored.runtime.director.goods,restored.climate.clock))
 # More than 100 years unavailable, and no arbitrary negative/missing fish channel.
 var inputs:Dictionary={}
 for id in Model.PROFILE:inputs[id]={}
 assert(Model.new().project(0,36527,inputs).is_empty())
 inputs.sepat[0]=-100
 assert(Model.new().project(0,1,inputs).is_empty())
 print("S19_ACTUAL_FISH_MODEL_REPLAY_PASS ",JSON.stringify({"source_fish":school.fish.size(),"closed_days":final_report.closed_calendar_days,"same_clock_1_to_10":true,"pending_until_day_close":true,"independent_sepat_witness":sepat,"all_cell_conservation":true,"coarse_fine_parity":true,"seven_day_parity":true,"save_restore":true,"tamper_rejected":true,"no_growth_without_feed":true,"legacy_visual_feed_unchanged":true,"harvest":false,"biological_calibration":false,"model_cells":final_report.cells}))
 get_tree().quit()
