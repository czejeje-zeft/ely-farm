"""Independently score actual native route, not final visual acceptance."""
import json,hashlib,sys,pathlib,struct,math
from PIL import Image
import numpy as np
P=pathlib.Path;out=P(sys.argv[1]);repo=P(sys.argv[2])
def read(n):return json.loads((out/n).read_text())
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def rgb(n):
 im=Image.open(out/(n+".png")).convert("RGB");assert im.size==(1280,700),n
 return np.array(im,dtype=np.int16)
d=read("mobile-estate-proof.json")
assert d["ok"] and d["normal_menu_new_save_continue"] and d["canonical_goods_inventory_exact"] and d["new_continue_before_any_visual_staging"] and d["visual_never_saved_or_resumed"]
assert d["renderer"]["actual_native"] and d["renderer"]["method"]=="mobile" and d["renderer"]["driver"]=="vulkan" and not d["renderer"]["physical_android"]
assert not d["new_live"]["clock"]["paused"] and not d["continue_live"]["clock"]["paused"]
assert d["actual_live_input"]["distance_m"]>.05 and d["actual_live_input"]["control_enabled"]
s=read("actual-live-save.json")
assert sha(out/"actual-live-save.json")==d["save"]["sha256"] and d["save"]["visual_clock_never_staged"]
assert s["version"]==2 and s["farm_runtime_s4"]["version"]==5 and s["inventory"]["version"]==2
assert s["farm_runtime_s4"]["director"]["goods"]==d["continue_live"]["state"]["director"]["goods"] and s["inventory"]==d["continue_live"]["inventory"]
assert d["continue_live"]["clock"]["elapsed_game_ms"]==d["continue_live"]["state"]["director"]["last_game_ms"]
ref=json.loads((repo/"qa/source-fixtures/a151-terrain-runtime/prior-day-source.json").read_text())
sky=json.loads((repo/"qa/source-fixtures/a151-mobile-estate-review/mobile-sky-accepted.json").read_text())
def env_bits(env):
 fields={"tonemap_exposure","tonemap_white","adjustment_brightness","adjustment_contrast","adjustment_saturation","background_energy_multiplier","fog_sky_affect"}
 assert set(env)==fields|{"tonemap_mode"} and type(env["tonemap_mode"]) is int
 assert all(type(env[k]) in (int,float) and math.isfinite(env[k]) for k in fields)
 return {**{k:struct.pack("<f",env[k]).hex() for k in fields},"tonemap_mode":env["tonemap_mode"]}
expected_env=env_bits(sky["environment"])
for phase in ("new_source","continue_source","final_visual_source"):
 x=d[phase]
 assert x["original_terrain_no_extension"] and x["terrain"]["rows"]==ref["material_receipt"]["textures"] and x["terrain"]["source_visible"] and x["terrain"]["source_image_bytes_sum_not_GPU_allocation"]==44670680
 assert x["terrain"]["shader"]==ref["source_shader_sha256"]
 assert x["sky"]["actual_shader"]==sky["active_shader_sha256"] and x["sky"]["source_shader"]==sky["source_shader_sha256"] and x["sky"]["texture_receipts"]==sky["source_texture_receipts"] and env_bits(x["sky"]["environment"])==x["sky"]["environment_binary32_le"]==expected_env and x["sky"]["display_only_adapter"]
 assert x["grass"]["mode"]==2 and x["grass"]["shader_unchanged"] and x["grass"]["original_A145_locked_appearance"]
 assert x["collisions"]["count"]==1003 and x["fixtures"]==45 and x["light_sources"]==75 and x["facade"]["all_wall_surfaces_exact_material"] and x["facade"]["solid_wall_meshes"]==108 and x["facade"]["white_gable_panels"]==4
 assert x["probes"]["total_world"]>=1 and x["probes"]["atlas_size_effective"]==256 and x["probes"]["roughness_layers_effective"]==8
 assert not x["probes"]["actual_gpu_atlas_occupancy_exposed"]
 assert x["collisions"]["semantic"]==d["new_source"]["collisions"]["semantic"]
 for k in ("sites_sha256","mask_sha256","height_grid_sha256"):assert x["grass"]["fixed_receipt"][k]==d["new_source"]["grass"]["fixed_receipt"][k]
assert d["new_source"]["world_id"]!=d["continue_source"]["world_id"] and d["new_source"]["terrain"]["tile_node_id"]!=d["continue_source"]["terrain"]["tile_node_id"]
assert d["continue_source"]["collisions"]["owner_sha256"]==d["final_visual_source"]["collisions"]["owner_sha256"] and d["continue_source"]["terrain"]==d["final_visual_source"]["terrain"]
for phase in ("new","continue"):
 assert any(x["phase"]==phase and x.get("complete") and [f["frame"] for f in x["native_frames"]]==[1,8,16] for x in d["probe_events"]),phase
ids={r["id"]:r for r in d["views"]}
assert len(ids)==len(d["views"])
required={"new-live-gameplay","continue-live-gameplay","clear-courtyard","clear-grass-2m","clear-grass-6m","terrain-exterior-normal-probe","terrain-exterior-source","terrain-exterior-id","terrain-exterior-background","terrain-exterior-restored-source","clear-farm-road","clear-livestock-yard","rain-instantaneous-courtyard","rain-historical-courtyard"}
required|={n+"-"+view for n in ("moon-down","moon-up") for view in ("porch","living","kitchen-library")}
assert required<=ids.keys()
assert [r["id"] for r in d["views"][:5]]==["new-live-gameplay","continue-live-gameplay","clear-courtyard","clear-grass-2m","clear-grass-6m"]
assert d["vegetation_priority"]=={"historical_clear_stamp":1811244600,"source_index":29771,"cloud_cover_pct":13.5,"rain_mm_per_hr":0.,"matched_clear_views":["clear-courtyard","clear-grass-2m","clear-grass-6m"],"actual_views_written_before_remaining_route":True,"visual_acceptance_not_claimed":True}
for n,r in ids.items():
 assert r["size"]==[1280,700] and sha(out/(n+".png"))==r["png_sha256"] and len(r["wall_frame_samples_ms"])==4 and r["timing_software_capped_not_hardware_fps"]
 assert r["actual_lighting"]["fixture_count"]==45 and r["actual_lighting"]["source_count"]==75
 if n.startswith("clear-") or n.startswith("terrain-exterior"):assert r["actual_lighting"]["primary_shadow_enabled"] and r["actual_lighting"]["primary_energy"]>0
 if n not in ("new-live-gameplay","continue-live-gameplay"):assert r["historical_visual_only"] and r["viewport_scale"]==1
for n,index,cloud in [("moon-down",29781,98.),("moon-up",31054,8.)]:
 v=d[n];assert v["far_geometry_witness_count"]>0 and v["native_visual_pixel_review_required"]
 for row in v["views"]:
  assert row["id"] in ids and row["owner_proof"]["ok"]
  p=row["owner_proof"];assert p["actual_weather"]["source_index"]==index and p["actual_weather"]["cloud_cover_pct"]==cloud and p["physical_rays"]["kitchen"]["physical_clear_and_blocked_ray_pass"]
  assert p["actual_r4_hall_owners"]["ok"] and p["actual_a122"]["proof"]["actual_material_slots"]==44 and p["actual_a122"]["proof"]["latest"]["night_emission_zero"]
  assert p["actual_facade"]["fixtures"]==45 and p["actual_facade"]["sources"]==75
w=d["wet_history"];assert w["live_moisture_unchanged"] and w["micro"]["process_timer_wraps"]>0 and w["actual_pool_count"]==4 and abs(w["source_wetness"]-.393469340287367)<1e-7 and abs(w["fine"]["rain_mm_exact_integral"]-10.3)<1e-7
assert all(d["terrain_owner_native_witness"][x] for x in ("source_material_exact_restored","collision_owners_exact_restored","real_probe_masks_unchanged"))
geo=rgb("terrain-exterior-geometric-roi");mask=rgb("terrain-exterior-id");bg=rgb("terrain-exterior-background")
ground=(geo[:,:,0]>128)&(mask[:,:,0]>mask[:,:,1]+50)&(mask[:,:,2]>mask[:,:,1]+50)
road=ground&(geo[:,:,1]>128);natural=ground&~road
assert int(natural.sum())>3000,"actual exposed original terrain owner mask insufficient"
def visible(im,m):return float(np.any(np.abs(im[m]-bg[m])>3,axis=1).mean())
cover={}
for name in ["terrain-exterior-normal-probe","terrain-exterior-source","terrain-exterior-restored-source"]:
 im=rgb(name);f=visible(im,natural);assert f>=.95,(name,f)
 cover[name]={"exposed_natural_visibility":f,"exposed_road_visibility":visible(im,road) if road.sum()>=100 else None}
 if road.sum()>=100:assert cover[name]["exposed_road_visibility"]>=.95
stats={"scope":"actual Mobile whole-estate source/geometry/gameplay compatibility and visibility proof; manual image review still required","source_27_exact":True,"actual_gameplay_New_Save_Continue":True,"actual_1003_static_colliders_45_fixtures_75_light_sources":True,"sky_analytic_display_only_preserved":True,"grass_locked_source":True,"actual_native_views":len(ids),"renderer":d["renderer"],"actual_terrain_owner_mask":{"ground_pixels":int(ground.sum()),"natural_pixels":int(natural.sum()),"road_pixels":int(road.sum()),"coverage":cover,"road_owner_occlusion_note":"physical road screenshot and ray gate, original tile road ROI is separately reported only when exposed","dynamic_world_full_frame_equality_not_claimed":True},"memory":{"initial_menu":d["initial_menu_memory"],"new":d["new_source"]["memory"],"saved_menu":d["save"]["menu_memory"],"continue":d["continue_source"]["memory"],"final_visual":d["final_visual_source"]["memory"],"probe_events":d["probe_events"],"probe_atlas":d["continue_source"]["probes"],"not_source_exclusive_bytes":True},"software_capped_frame_wall_samples":{n:r["wall_frame_samples_ms"] for n,r in ids.items()},"requires_manual_native_visual_review":["terrain seam/road","grass visual","trees brightness night/moon","shadow clipping/actual occlusion","A55 interior/white facade","historical wetness"],"physical_Android":False,"photoreal_claimed":False,"production_promotion":False}
(out/"mobile-estate-score.json").write_text(json.dumps(stats,indent=2)+"\n")
print("A151_MOBILE_ESTATE_STRICT_ROUTE_TECHNICAL_PASS_MANUAL_VISUAL_REVIEW_REQUIRED")
