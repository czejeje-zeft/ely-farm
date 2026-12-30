extends "res://estate_integrated_a115_life_s7d_review.gd"
## Isolated successor of current A124: inherited sky/tree/A55, mask, lazy vehicles, S9 and Back.
## Runtime S11 v5 via additive zone/migration hooks; farm rebase dependency.
## Native combined-world compilation/QA required before promotion.
const Runtime8Tools=preload("res://sim_estate_runtime_s8_tool_candidate.gd")
const Shop8Tools=preload("res://sim_goods_shop_hud_s8_tools.gd")
const Shelf8Tools=preload("res://workshop_tool_store_binding_s8.gd")
const Panel8Tools=preload("res://tool_store_panel_s8.gd")
const ToolWorld8=preload("res://purchased_tool_world_binding_s8.gd")
const ToolProjection8=preload("res://tool_inventory_base_projection_s8.gd")
const Custody8=preload("res://tool_custody_s8.gd")
const RiceField=preload("res://rice_field_binding_s12.gd")
const RicePlot=preload("res://rice_plot_interaction_s12.gd")
const RiceSplit=preload("res://rice_split_port_s11.gd")
const RiceAuthority=preload("res://rice_swath_authority_s11.gd")
const RiceHandoff=preload("res://rice_clock_handoff_s12.gd")
var rice_field_s12:RiceField
var rice_plot_s12:RicePlot
var rice_handoff_s12:RiceHandoff
var rice_authority_s12:RiceAuthority
const RiceBank=preload("res://rice_bank_ports_s13.gd")
var rice_bank_s13:RiceBank
var source_ready12:=false
var store_port8:Shelf8Tools
var store_ui8:Panel8Tools
var tool_world8:ToolWorld8
var source_ready8:=false
var resume_intent8:=false
func a33_path()->String:return "user://elyfarm-a124-farm-life-review-save.json"
func settings_path()->String:return "user://elyfarm-a124-farm-life-review-settings.json"
func control_path()->String:return "user://elyfarm-a124-farm-life-review-controls.json"
func candidate_inventory_for_base_restore(data:Dictionary)->Dictionary:return ToolProjection8.project(data)
func create_sim_runtime()->SimRuntime:
 var r:=Runtime8Tools.new()
 if resume_intent8 and int(loaded.get("farm_runtime_s4",{}).get("version",0))==4:
  # Only isolated review Continue from an explicitly copied v4 save.
  # Parent S11 migrates the old maize work once; no implicit new-world fallback.
  if not r.prepare_explicit_v4_migration(loaded.get("crop_work_s4",{})):simulation_fault="S8/S11 explicit v4 migration request rejected"
 return r
func assets_ready8()->bool:
 for kind in Custody8.KINDS.values():
  if not ResourceLoader.exists("res://assets/generated/tools-a13/"+str(kind)+"-mid.glb","PackedScene"):return false
 return true
func create_farm_shop()->SimShop:
 var s:=Shop8Tools.new()
 if not assets_ready8() or not (shared_runtime as Runtime8Tools).bind_tool_inventory(candidate_inventory,loaded.get("inventory",{})):
  simulation_fault="S8 exact tool assets or canonical inventory rejected"
  return s
 if not s.bind_tool_custody((shared_runtime as Runtime8Tools).tool_custody):simulation_fault="S8 shop custody binding rejected"
 return s
func owned_tool_modal8()->bool:return is_instance_valid(store_ui8) and is_instance_valid(store_ui8.root) and store_ui8.root.visible
func other_actual_modal101()->bool:return super.other_actual_modal101() or owned_tool_modal8()
func can_use_shop99()->bool:return super.can_use_shop99() and is_instance_valid(player) and player.application_input_available() and not owned_tool_modal8() and source_ready8 and source_ready12
func store_guard8()->bool:
 return source_ready8 and source_ready12 and simulation_fault.is_empty() and is_instance_valid(player) and player.application_input_available() and (player.control_enabled or owned_tool_modal8()) and not super.other_actual_modal101() and not calendar_hud.modal.visible and not life_hud.modal.visible and not pause_ui.visible and not map_ui.visible and not shortcuts89.menu_panel.visible and not active_car() and not active_bike() and not tractor.has_driver() and not simulation_climate.clock.paused
func _ready()->void:
 resume_intent8=GameState.resume_requested
 await super._ready()
 if not simulation_fault.is_empty() or (resume_intent8 and loaded.is_empty()):
  simulation_fault="S8 world or saved inventory rejected: "+simulation_fault
  player.set_control(false);push_error(simulation_fault);return
 var c:Custody8=(shared_runtime as Runtime8Tools).tool_custody
 var w:WorkshopA17Builder=(geometry as EstateGeometryA40).workshop
 if c==null or not is_instance_valid(w):
  simulation_fault="S8 canonical runtime or workshop missing";player.set_control(false);push_error(simulation_fault);return
 store_port8=Shelf8Tools.new()
 if not store_port8.install_source(w,w.interior,c,player,player.head,Callable(self,"store_guard8")):
  simulation_fault="S8 exact HAND TOOLS source shape not unique";player.set_control(false);push_error(simulation_fault);return
 store_ui8=Panel8Tools.new();add_child(store_ui8)
 var safe_provider:=func():return mobile84.safe_edges if is_instance_valid(mobile84) else {"left":12.,"right":12.,"top":12.,"bottom":12.}
 # S9 is the central modal owner; do not disable/re-enable shortcuts
 # independently or synthesize duplicate close/equip events.
 if not store_ui8.install(store_port8,func():shortcuts89.release_actions(),func():shortcuts89.release_actions(),safe_provider):
  simulation_fault="S8 store modal installation failed";player.set_control(false);push_error(simulation_fault);return
 tool_world8=ToolWorld8.new();add_child(tool_world8)
 if not tool_world8.install(c,self):
  simulation_fault="S8 tool projection rejected";player.set_control(false);push_error(simulation_fault);return
 var prior_eyes:Callable=calendar_hud.eyes
 calendar_hud.eyes=func():return owned_tool_modal8() or (prior_eyes.is_valid() and bool(prior_eyes.call()))
 source_ready8=true;print("S8_WORKSHOP_TOOL_STORE_READY ",JSON.stringify(store_port8.proof))
 var prior_control:bool=player.control_enabled
 player.set_control(false);android_back_s10.active_runtime=false
 if shared_runtime.director.physical_registry!=(shared_runtime as Runtime8Tools).registry:
  simulation_fault="S12 duplicated canonical registry";player.set_control(false);push_error(simulation_fault);return
 rice_field_s12=RiceField.new();rice_field_s12.name="ExactRiceSourceStripS12";geometry.add_child(rice_field_s12)
 var r:Dictionary=rice_field_s12.install(geometry,(geometry as EstateGeometryA47).source_crops,farm_bindings.cell,true)
 if not r.get("ok",false):simulation_fault="Rice source reservation rejected: "+str(r);player.set_control(false);push_error(simulation_fault);return
 await get_tree().physics_frame
 if not rice_field_s12.validate_physical_start():simulation_fault="Rice source machine collision gate rejected";player.set_control(false);push_error(simulation_fault);return
 rice_plot_s12=RicePlot.new();geometry.add_child(rice_plot_s12);rice_plot_s12.global_position=Vector3(-150.,.05,-72.)
 if not rice_plot_s12.setup(shared_runtime,player):simulation_fault="Rice plot source interaction rejected";player.set_control(false);push_error(simulation_fault);return
 # The small source E/touch input proxy is not a physical crop obstacle.
 rice_field_s12.combine.add_collision_exception_with(rice_plot_s12.input_body)
 rice_bank_s13=RiceBank.new();rice_bank_s13.name="ExactRiceBankControlsS13";add_child(rice_bank_s13)
 if not rice_bank_s13.install(shared_runtime,player,grain,farm_bindings.retired):simulation_fault="Rice source bank control/retirement rejection";player.set_control(false);push_error(simulation_fault);return
 if not android_back_s10.activate():simulation_fault="Combined Back activation rejected";push_error(simulation_fault);return
 source_ready12=true;player.set_control(prior_control);print("A124_FARM_LIFE_SOURCE_READY ",JSON.stringify({"field":rice_field_s12.receipt,"bank":rice_bank_s13.receipt}))
 await install_terrain_a151_review()
 install_grass_a150_review()
 if terrain_proof_a151.get("applied",false) and not grass_proof_a150.get("applied",false):
  terrain_a151.restore();terrain_a151.queue_free();terrain_a151=null
  terrain_proof_a151["applied"]=false;terrain_proof_a151["reason"]="combined grass companion gate failed; exact source restored"
 terrain_a151_ready=true
 print("A151_TERRAIN_RUNTIME_GATE ",JSON.stringify(terrain_proof_a151))
func _process(dt:float)->void:
 super._process(dt)
 if not simulation_fault.is_empty() or not is_instance_valid(rice_plot_s12):return
 var rt:=shared_runtime as Runtime8Tools
 var q:Dictionary=rt.registry.active_record(rt.registry.RICE)
 var stage:String=rt.director.crops.stage(q.id) if not q.is_empty() else "empty"
 if not rice_field_s12.rice_visual.sync_crop(q,stage):simulation_fault="Rice phase model rejected";push_error(simulation_fault);return
 rice_plot_s12.manual.observe(simulation_climate.last_receipt,explicit_crop_sleep or not player.input_available())
func commission_actual_rice_source()->bool:
 # Deliberately not called from input/ready. Exact world seat/controls and
 # physical native QA are still required before operation is enabled.
 if not is_instance_valid(rice_field_s12) or not is_instance_valid(rice_plot_s12) or is_instance_valid(rice_handoff_s12):return false
 var split:=RiceSplit.new();rice_authority_s12=RiceAuthority.new()
 if not rice_authority_s12.bind(shared_runtime,split,rice_field_s12.combine,rice_field_s12.source):rice_authority_s12=null;return false
 rice_handoff_s12=RiceHandoff.new();add_child(rice_handoff_s12)
 return rice_handoff_s12.configure(shared_runtime,rice_field_s12.combine,rice_authority_s12,Callable(self,"apply_farm_clock_kitchen"))
func apply_farm_clock_kitchen(receipts:Array)->void:
 if is_instance_valid(kitchen_ui):
  var typed:Array[Dictionary]=[];typed.assign(receipts);kitchen_ui.apply_job_receipts(typed)
func toggle_pause()->void:
 if owned_tool_modal8():store_ui8.close();return
 super.toggle_pause()
func toggle_map()->void:
 if owned_tool_modal8():return
 super.toggle_map()
func state_a30()->Dictionary:
 var d:Dictionary=super.state_a30()
 if d.is_empty():return d
 if is_instance_valid(shared_runtime):d["inventory"]=(shared_runtime as Runtime8Tools).tool_inventory_state()
 return d
func write_a30_save()->bool:
 if not source_ready12 or not is_instance_valid(rice_field_s12) or not is_instance_valid(rice_plot_s12) or (is_instance_valid(rice_handoff_s12) and rice_handoff_s12.active):return false
 if rice_authority_s12!=null and not rice_authority_s12.save_safe():return false
 if not source_ready8 or owned_tool_modal8() or not simulation_fault.is_empty() or (shared_runtime as Runtime8Tools).tool_inventory_state().is_empty():return false
 return super.write_a30_save()
func save_and_menu()->void:
 if write_a30_save():
  save_quality78();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_integrated_a124_farm_life_review.tscn")

# Explicit review-only opt-in. Normal menu and save schema remain unchanged.
# R5 terrain was a separate frozen QA pilot and is not authorized here.
const GrassA150=preload("res://grass_a150_runtime_adapter.gd")
var grass_a150:GrassA150
var grass_proof_a150:Dictionary={}
func install_grass_a150_review()->void:
 var args:=OS.get_cmdline_user_args()
 grass_proof_a150={"requested":false,"applied":false,"mode":"original","r5_terrain":false}
 if "--a150-grass-r5" in args:
  grass_proof_a150["requested"]=true;grass_proof_a150["reason"]="R5 terrain runtime held: separate approval required"
 elif "--a151-grass-r5" in args and not terrain_proof_a151.get("applied",false):
  grass_proof_a150["requested"]=true;grass_proof_a150["reason"]="combined terrain prerequisite rejected; source retained"
 elif "--a150-grass-only" in args or "--a151-grass-r5" in args:
  grass_proof_a150["requested"]=true
  if DisplayServer.get_name()=="headless":
   grass_proof_a150["reason"]="native visual mode required"
  elif not simulation_fault.is_empty() or not source_ready8 or not source_ready12 or not lawn_pbr_proof_a125r2.get("applied",false):
   grass_proof_a150["reason"]="inherited canonical world/A125 gate unavailable"
  else:
   grass_a150=GrassA150.new()
   var setup:=grass_a150.setup(self)
   grass_proof_a150["setup"]=setup
   if setup.get("ok",false) and grass_a150.set_enabled(true):
    grass_proof_a150["applied"]=true;grass_proof_a150["mode"]="grass+r5" if terrain_proof_a151.get("applied",false) else "grass-only";grass_proof_a150["r5_terrain"]=terrain_proof_a151.get("applied",false)
    grass_proof_a150["owner_proof"]=grass_a150.proof()
   else:
    grass_proof_a150["reason"]=setup.get("reason","exact owner parity rejected")
    grass_a150=null
 print("A150_GRASS_RUNTIME_GATE ",JSON.stringify(grass_proof_a150))

# A151 separately authorized review mode. Default and legacy held mode retained.
const TerrainA151=preload("res://terrain_a151_r5_runtime.gd")
var terrain_a151:TerrainA151
var terrain_proof_a151:Dictionary={}
var terrain_a151_ready:=false
func install_terrain_a151_review()->void:
 var args:=OS.get_cmdline_user_args()
 terrain_proof_a151={"requested":false,"applied":false,"mode":"original"}
 if not "--a151-grass-r5" in args:return
 terrain_proof_a151["requested"]=true
 if "--a150-grass-r5" in args:
  terrain_proof_a151["reason"]="legacy held mode takes precedence";return
 if DisplayServer.get_name()=="headless" or OS.get_name() not in ["Linux","Windows"]:
  terrain_proof_a151["reason"]="unsupported or unverified physical native platform";return
 if not source_ready8 or not source_ready12 or not simulation_fault.is_empty() or not lawn_pbr_proof_a125r2.get("applied",false):
  terrain_proof_a151["reason"]="canonical inherited source gate unavailable";return
 var prior:bool=player.control_enabled;var back_active:bool=android_back_s10.active_runtime
 player.set_control(false);android_back_s10.active_runtime=false
 terrain_a151=TerrainA151.new();terrain_a151.name="A151ExactR5Runtime";add_child(terrain_a151)
 terrain_proof_a151=await terrain_a151.install(self);terrain_proof_a151["requested"]=true
 if not terrain_proof_a151.get("applied",false):
  terrain_a151.queue_free();terrain_a151=null
 player.set_control(prior);android_back_s10.active_runtime=back_active
func apply_a55_sample(s:Dictionary)->void:
 super.apply_a55_sample(s)
 if is_instance_valid(terrain_a151) and terrain_proof_a151.get("applied",false) and is_instance_valid(terrain_a151.native) and terrain_a151.native.active:
  if not terrain_a151.apply_live_weather():
   if grass_a150!=null:grass_a150.restore()
   grass_proof_a150["applied"]=false;grass_proof_a150["r5_terrain"]=false;grass_proof_a150["mode"]="original"
   terrain_proof_a151["applied"]=false;terrain_proof_a151["reason"]="live source/quality guard changed; exact original restored"
   terrain_a151.queue_free();terrain_a151=null

