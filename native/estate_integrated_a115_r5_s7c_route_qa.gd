extends "res://estate_integrated_a115_r5_seating_overlay.gd"
## Isolated A115 S7B actual field → ninth existing silage bay through native input.
## New saves sealed job; separate process Continue cures it after 21 historical days.
var route:Array=[]
func a33_path()->String:return "user://elyfarm-a115-r5-s7c-route-qa-save.json"
func settings_path()->String:return "user://elyfarm-a115-r5-s7c-route-qa-settings.json"
func control_path()->String:return "user://elyfarm-a115-r5-s7c-route-qa-controls.json"
func save_and_menu()->void:
 push_error("Isolated S7B route must never enter a production menu")
 get_tree().quit(2)
func _ready()->void:
 assert("--a115-r5-s7c-route-qa" in OS.get_cmdline_user_args() and "--a115-combined-qa" in OS.get_cmdline_user_args())
 GameState.resume_requested="--a115-r5-s7c-resume-qa" in OS.get_cmdline_user_args()
 GameState.render_quality=0;GameState.adaptive_resolution=false
 assert(FileAccess.file_exists(a33_path())==GameState.resume_requested,"Isolated S7B route requires fresh New save or exact prior Continue")
 await super._ready()
 assert(simulation_fault.is_empty() and is_instance_valid(preservation_bindings))
 assert(home.house.doors.size()==12 and home.house.window_count==17 and lights_a55.fixture_count==45 and player.blink_ready and proof_lights.get("r4_lounge_existing_fixture_relocated",false))
 assert_actual_celestial_s7b()
 call_deferred("review_resume" if GameState.resume_requested else "review_new")
func assert_actual_celestial_s7b()->void:
 var s:Dictionary=simulation_climate.sample();assert(s.has("solar"));var ray:Vector3=s.solar.sun_direction_world
 var binding:Variant=climate_director.get("celestial_binding110");var d:Dictionary=binding.last;var moon:Dictionary=d.lunar;var m:Vector3=moon.direction
 assert(ray.dot(d.sky_disk_direction)>.9999 and m.dot(d.moon_sky_direction)>.9999 and float(moon.nominal_local_unix)==float(s.nominal_local_unix))
 var use_moon:bool=s.solar.elevation_deg< -6.;var expected:Vector3=m if use_moon else ray
 assert(geometry.sun.global_basis.z.dot(expected)>.9999 and binding.sun==geometry.sun and d.primary_body==("moon" if use_moon else "sun"))
 assert(not use_moon or geometry.sun.light_energy<.002);assert(use_moon or float(d.lunar_display.energy)==0.)
 assert(binding.moon_mesh.get_parent()==geometry.sun and binding.moon_mesh.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and binding.moon_mesh.visible==(float(d.lunar_display.disk_visibility)>.001))
 assert(climate_director.climate==simulation_climate and lights_a55.clock==simulation_climate and lights_a55.fixture_count==45)
 print("A115_R5_S7C_ACTUAL_CELESTIAL_CORRECT ",{"clock_ms":simulation_climate.clock.game_ms,"nominal_local_unix":s.nominal_local_unix,"solar_elevation":s.solar.elevation_deg,"moon_elevation":moon.elevation_deg,"moon_illumination":moon.illumination_fraction,"primary":d.primary_body,"primary_dot":geometry.sun.global_basis.z.dot(expected),"light_energy":geometry.sun.light_energy})
func tap_at(target:EstateInteractable,approach:Vector3,height:float)->void:
 player.global_position=approach;player.velocity=Vector3.ZERO
 await wait_ticks(5);await aim_a30(target.global_position+Vector3.UP*height)
 assert(player.hit_interactable()==target,"actual ray failed "+str(target.name)+" actual "+str(player.hit_interactable()))
 await tap_a30("interact");route.append({"target":str(target.name),"message":target.last_message})
func bunker_tap(role:String)->void:
 var port:EstateInteractable=preservation_bindings.ports["silage-9:"+role]
 var at:Vector3=port.global_position+Vector3(0,-1.20,1.25)
 await tap_at(port,at,0.)
func apply_qa_receipt(explicit_sleep:bool)->void:
 var r:Dictionary=simulation_climate.last_receipt
 var x:Dictionary=shared_runtime.consume_receipt(r);assert(x.ok)
 var jobs:Array[Dictionary]=[];jobs.assign(x.get("kitchen_receipts",[]));kitchen_ui.apply_job_receipts(jobs)
 farm_bindings.consume_receipt(r,explicit_sleep);assert(feed_needs_receipt101(r))
 farm_services.sync_after_shared_receipt()
 moisture.advance(float(r.elapsed_game_ms)/60000.,float(simulation_climate.sample().rain));climate_director.apply_sample();apply_a55_sample(simulation_climate.sample());assert_actual_celestial_s7b()
func assert_source_controls_s7b()->void:
 var s:Dictionary=preservation_bindings.proof();var controls:Array=s.physical_source_controls
 assert(controls.size()==27 and preservation_bindings.ports.size()==27 and preservation_bindings.labels.size()==16 and int(s.other_storage_ports_pending)==6 and int(s.additional_physical_hay_controls)==1)
 assert(s.actual_bunker_sources.size()==9)
 var seen:Dictionary={};var by_origin:Dictionary={}
 for e in farm_bindings.retired:by_origin[str(e.old_path)]=e
 for e in controls:
  assert(not seen.has(int(e.body_id)));seen[int(e.body_id)]=true
  assert(by_origin.has(str(e.source_path)))
  var actual:Dictionary=by_origin[str(e.source_path)];assert(int(actual.body_id)==int(e.body_id) and str(actual.transform)==str(e.source_transform))
 for n in range(1,10):
  var destination:String="silage-"+str(n)
  assert(s.actual_bunker_sources.has(destination))
  for role in ["in","seal","out"]:
   var key:String=role if n==1 else destination+":"+role;var target:FeedPreservationBunkerPortS7=preservation_bindings.ports[key]
   assert(target.destination==destination and target.role==role and target.body.is_in_group("estate_interactable") and target.body.collision_layer==1 and target.body.get_parent()==target)
 # Exact original capacity and catalog extension; no new storage volume.
 var expected:Dictionary=SimFeedPreservationS7.extend_zones(SimLivestockSchemaS5.extend_zones(SimEconomyCatalogS4.zones()))
 assert(shared_runtime.director.goods.zones==expected)
func assert_arrival_closed_s7b()->void:
 var r:RuntimeS7=shared_runtime as RuntimeS7;var p:SimFeedPreservationS7=r.preservation;var report:Dictionary=p.reserve_report()
 assert(not r.livestock_arrived and not r.arrival_readiness().ready and not report.ready_for_arrival and int(report.qualified_complete_ration_g)==0)
 assert(int(report.unqualified_storage_entries)==0 and int(report.source_backed_silage_bunkers)==9)
 var blocked:Dictionary=r.request_arrival("s7b-arrival-must-reject",true,true);assert(not bool(blocked.ok) and not r.livestock_arrived)
func review_new()->void:
 var r:RuntimeS7=shared_runtime as RuntimeS7;var p:SimFeedPreservationS7=r.preservation;var g=r.director.goods;var c=farm_bindings.cell;var st:Dictionary=farm_bindings.stations
 assert(p.goods==g and p.clock==simulation_climate.clock and p.utility==r.utility and not r.livestock_arrived and not r.arrival_readiness().ready)
 assert(p.jobs.is_empty() and p.receipts.is_empty() and g.stock("feedbank","maize_stover")==0 and p.reserve_report().stored_ingredient_dry_g==0)
 assert_source_controls_s7b()
 var old:Dictionary=grain.ledger.state();var old_crop:Dictionary=farm_bindings.proof()
 await bunker_tap("in");assert(not preservation_bindings.ports["silage-9:in"].last_result.ok)
 var approach:=geometry.v(158.9025,119.97,.12)
 await tap_at(field_spade,geometry.v(165.,122.5,.12),field_spade.bounds.size.y*.5)
 await tap_a30("equip_toggle");assert(player.inventory.equipped=="field-spade")
 player.global_position=grain.to_global(Vector3(0,.04,11.05));player.velocity=Vector3.ZERO
 if not grain.shutter.opened:
  await actual_bank_interact(grain.shutter,0.,-.04,330);assert(grain.shutter.opened)
 await bank_go(0.,8.6,"actual grain entry")
 await bank_go(0.,3.03,"actual central aisle")
 await bank_go(.9,-2.03,"actual maize seed source port")
 await tap_at(st.seedbank,grain.to_global(Vector3(.9,.17,-2.03)),0.)
 assert(g.stock("house-carried","maize_grain_seed")==20)
 await tap_at(c,approach,.30);assert(c.phase_name=="sown")
 explicit_crop_sleep=true;simulation_climate.advance_minutes(1440.*180.);apply_qa_receipt(true);explicit_crop_sleep=false
 assert(c.phase_name=="mature" and r.director.crops.stage(c.active_cycle_id())=="harvestable")
 await tap_at(home.tool_bucket,home_target(1.72,11.05),home.tool_bucket.bounds.size.y*.53)
 await tap_a30("equip_next");if player.inventory.equipped!="wooden-bucket":await tap_a30("equip_next")
 assert(player.inventory.equipped=="wooden-bucket")
 await tap_at(c,approach,.30);assert(c.work_active)
 for i in range(24):
  simulation_climate.advance(1.);apply_qa_receipt(false);await get_tree().physics_frame
 assert(c.phase_name=="harvested" and c.harvested_receipt.ok)
 var grain_g:int=g.stock(c.FIELD_ZONE,"maize_grain");var stover_g:int=g.stock(c.FIELD_ZONE,"maize_stover")
 assert(stover_g>0 and grain_g>0)
 await tap_at(st["field-crate"],geometry.v(162.2,122.3,.12),st["field-crate"].interaction_height)
 await tap_at(st.dispatch,grain.to_global(Vector3(.9,.17,-1.07)),0.)
 assert(g.stock("farm","maize_grain")==grain_g)
 var trips:int=0
 while g.stock(c.FIELD_ZONE,"maize_stover")>0 and trips<10:
  await tap_at(st["field-crate"],geometry.v(162.2,122.3,.12),st["field-crate"].interaction_height)
  assert(g.stock("house-carried","maize_stover")>0)
  await tap_at(st.feedbank,forage.to_global(Vector3(-.85,.04,10.15)),0.)
  trips+=1
 assert(trips>1 and g.stock("feedbank","maize_stover")==stover_g)
 var input:Dictionary=p.inspect_input();assert(input.ok and int(input.wet_g)==stover_g and int(input.dry_g)>0)
 await bunker_tap("in")
 assert(p.jobs.size()==1 and p.active_tx("silage-1").is_empty() and not p.active_tx("silage-9").is_empty() and g.stock("feedbank","maize_stover")==0 and g.stock(p.PROCESS_ZONE,"maize_stover")==0 and g.stock("silage-9","maize_stover")==stover_g)
 assert(p.reserve_report().stored_ingredient_dry_g==0 and p.reserve_report().active_batches==1);assert_arrival_closed_s7b()
 await bunker_tap("in");assert(not preservation_bindings.ports["silage-9:in"].last_result.ok and p.jobs.size()==1)
 await bunker_tap("out");assert(not preservation_bindings.ports["silage-9:out"].last_result.ok)
 var energy:int=r.utility.energy_used_wh
 await bunker_tap("seal")
 assert(p.jobs.values()[0].phase=="curing" and p.jobs.values()[0].power_wh==r.utility.energy_used_wh-energy)
 await bunker_tap("out");assert(not preservation_bindings.ports["silage-9:out"].last_result.ok and p.receipts.is_empty())
 await bunker_tap("seal");assert(not preservation_bindings.ports["silage-9:seal"].last_result.ok)
 assert(grain.ledger.state()==old and farm_bindings.proof().canonical_reused_ports==old_crop.canonical_reused_ports)
 # Same actual nominal clock and shared receipt: advance to 21:00 only
 # after sealing the previously verified job. Save the actual night state.
 var cd:Dictionary=simulation_climate.clock.calendar();var extra:float=fposmod(1260.-float(cd.hour*60+cd.minute)-float(cd.second)/60.,1440.)
 if extra>.001:
  explicit_crop_sleep=true;simulation_climate.advance_minutes(extra);apply_qa_receipt(true);explicit_crop_sleep=false
 assert(simulation_climate.sample().solar.elevation_deg< -6. and climate_director.get("celestial_binding110").last.primary_body=="moon")
 assert_source_controls_s7b();assert_arrival_closed_s7b()
 assert(r.state().version==4 and write_a30_save())
 var disk:Dictionary=GameState.read_json(a33_path());assert(disk.version==2 and disk.farm_runtime_s4.version==4 and disk.farm_runtime_s4.preservation_s7.jobs.size()==1 and disk.farm_runtime_s4.preservation_s7.jobs.values()[0].destination=="silage-9")
 print("A115_R5_S7C_ACTUAL_NEW_PASS ",JSON.stringify({"actual_field":true,"harvest_receipts":r.director.crops.receipts.size(),"actual_stover_wet_g":stover_g,"actual_stover_dm_g":input.dry_g,"receipt_source_events":input.source_events,"trips":trips,"actual_inputs":route.size(),"actual_bunker_source":preservation_bindings.proof(),"sealed_job":p.jobs.values()[0],"legacy_unchanged":true,"year1_locked":true,"save_v4":true,"staged_cross_estate_approaches":true}))
 get_tree().quit()
func review_resume()->void:
 await wait_ticks(10)
 var r:RuntimeS7=shared_runtime as RuntimeS7;var p:SimFeedPreservationS7=r.preservation;var g=r.director.goods
 assert(loaded.farm_runtime_s4.version==4 and p.jobs.size()==1 and p.receipts.is_empty() and farm_bindings.cell.phase_name=="harvested")
 var tx:String=str(p.jobs.keys()[0]);var job:Dictionary=p.jobs[tx].duplicate(true)
 assert(job.phase=="curing" and job.destination=="silage-9" and g.stock(p.PROCESS_ZONE,"maize_stover")==0 and g.stock("silage-9","maize_stover")==int(job.qty) and g.stock("silage-9","forage-silage:maize_stover")==0)
 assert_source_controls_s7b();assert_arrival_closed_s7b();assert(p.reserve_report().stored_ingredient_dry_g==0)
 assert(not r.livestock_arrived and not r.arrival_readiness().ready)
 await bunker_tap("out");assert(not preservation_bindings.ports["silage-9:out"].last_result.ok)
 explicit_crop_sleep=true;simulation_climate.advance_minutes(1440.*21.);apply_qa_receipt(true);explicit_crop_sleep=false
 await bunker_tap("out");assert(p.jobs.is_empty() and p.receipts.size()==1 and p.receipts.has(tx))
 var out:Dictionary=p.receipts[tx];assert(out.input_wet_g==out.output_wet_g+out.dry_loss_g+out.water_removed_g and out.input_dm_g==out.output_dm_g+out.dry_loss_g and g.stock(p.PROCESS_ZONE,"maize_stover")==0 and g.stock("silage-9","maize_stover")==0)
 assert(out.destination=="silage-9" and g.stock("silage-9","forage-silage:maize_stover")==int(out.output_wet_g) and g.stock("silage-1","forage-silage:maize_stover")==0 and p.reserve_report().stored_ingredient_dry_g==int(out.output_dm_g))
 assert(not g.buy("s7b-merchant-invalid","shop","feedbank","forage-silage:maize_stover",100).ok and not g.transfer("s7b-public-invalid","silage-9","farm","forage-silage:maize_stover",1).ok)
 var receipt_count:int=g.transactions.size();await bunker_tap("out");assert(p.receipts.size()==1 and g.transactions.size()==receipt_count)
 assert_source_controls_s7b();assert_arrival_closed_s7b();assert(write_a30_save())
 var disk:Dictionary=GameState.read_json(a33_path());assert(disk.farm_runtime_s4.version==4 and disk.farm_runtime_s4.preservation_s7.receipts.size()==1 and disk.farm_runtime_s4.preservation_s7.jobs.is_empty())
 print("A115_R5_S7C_ACTUAL_CONTINUE_PASS ",JSON.stringify({"actual_curing_21_days":true,"source_harvest_receipt_restored":true,"actual_finish_E":true,"output":out,"one_preservation_receipt":true,"duplicate_no_change":true,"reserve_report":p.reserve_report(),"save_v4":true,"year1_locked":true,"not_complete_ration":true}))
 get_tree().quit()

