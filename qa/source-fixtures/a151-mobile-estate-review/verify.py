"""Actual normal-New vegetation visual baseline, not a visual improvement verdict."""
import json,hashlib,sys,pathlib,struct,math
from PIL import Image
P=pathlib.Path;out=P(sys.argv[1]);repo=P(sys.argv[2])
def read(n):return json.loads((out/n).read_text())
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def f32(v):assert type(v) in (int,float) and math.isfinite(v);return struct.pack("<f",v).hex()
def env_bits(env):
 fields={"tonemap_exposure","tonemap_white","adjustment_brightness","adjustment_contrast","adjustment_saturation","background_energy_multiplier","fog_sky_affect"}
 assert set(env)==fields|{"tonemap_mode"} and type(env["tonemap_mode"]) is int
 return {**{k:f32(env[k]) for k in fields},"tonemap_mode":env["tonemap_mode"]}
def native_fields(actual,expected):
 assert set(actual)==set(expected)
 for k,b in expected.items():
  a=actual[k]
  if type(b) in (bool,str):assert type(a) is type(b) and a==b,(k,a,b)
  elif k in {"ambient_light_source","reflected_light_source","tonemap_mode"}:assert type(a) is int and a==b,(k,a,b)
  else:assert f32(a)==f32(b),(k,a,b)
d=read("mobile-estate-proof.json")
assert d["ok"] and d["normal_new_confirmed"] and d["matched_priority_pair_captured"] and d["vegetation_pair_comparable_static_source_only"] and d["no_save_continue_or_weather_replay"] and not d["hardware_fps_claimed"] and not d["source_changed"]
assert d["renderer"]["actual_native"] and d["renderer"]["method"]=="mobile" and d["renderer"]["driver"]=="vulkan" and not d["renderer"]["physical_android"]
assert not d["new_live_clock"]["paused"] and not (out/"actual-live-save.json").exists()
ref=json.loads((repo/"qa/source-fixtures/a151-terrain-runtime/prior-day-source.json").read_text())
q=repo/"qa/source-fixtures/a151-mobile-estate-review"
sky=json.loads((q/"mobile-sky-accepted.json").read_text())
gl=json.loads((q/"vegetation-gl-reference.json").read_text())
assert sha(q/"vegetation-gl-reference.json")==d["archived_gl_reference_sha256"]=="9a436e5f8c1b6bde7bd0a148ac2d0319aa74dae77944f3397fe647771168e491"
assert gl["archive_sha256"]=="a345c3b0801539433b0e4d27f24160da342b2ec8b6979dfb99ef40927cf57dd2" and gl["proof_sha256"]=="af9724b0fa7efb55de3f90cf7684d3df99e3a7ed64925a02b8a6dc936b5da4b7"
expected_env=env_bits(sky["environment"])
for phase in ("new_source","final_visual_source"):
 x=d[phase]
 assert x["original_terrain_no_extension"] and x["terrain"]["rows"]==ref["material_receipt"]["textures"] and x["terrain"]["source_visible"] and x["terrain"]["source_image_bytes_sum_not_GPU_allocation"]==44670680
 assert x["terrain"]["shader"]==ref["source_shader_sha256"]
 assert x["sky"]["actual_shader"]==sky["active_shader_sha256"] and x["sky"]["source_shader"]==sky["source_shader_sha256"] and x["sky"]["texture_receipts"]==sky["source_texture_receipts"] and env_bits(x["sky"]["environment"])==x["sky"]["environment_binary32_le"]==expected_env and x["sky"]["display_only_adapter"]
 assert x["grass"]["mode"]==2 and x["grass"]["shader_unchanged"] and x["grass"]["original_A145_locked_appearance"]
 assert x["collisions"]["count"]==1003 and x["fixtures"]==45 and x["light_sources"]==75 and x["facade"]["all_wall_surfaces_exact_material"] and x["facade"]["solid_wall_meshes"]==108 and x["facade"]["white_gable_panels"]==4
 assert x["probes"]["total_world"]>=1 and x["probes"]["atlas_size_effective"]==256 and x["probes"]["roughness_layers_effective"]==8 and not x["probes"]["actual_gpu_atlas_occupancy_exposed"]
 assert x["collisions"]["semantic"]==d["new_source"]["collisions"]["semantic"]
 for k in ("sites_sha256","mask_sha256","height_grid_sha256"):assert x["grass"]["fixed_receipt"][k]==d["new_source"]["grass"]["fixed_receipt"][k]
assert d["new_source"]["world_id"]==d["final_visual_source"]["world_id"] and d["new_source"]["terrain"]==d["final_visual_source"]["terrain"]
assert d["new_source"]["collisions"]["owner_sha256"]==d["final_visual_source"]["collisions"]["owner_sha256"] and d["new_source"]["facade"]==d["final_visual_source"]["facade"]
assert any(x["phase"]=="new" and x.get("complete") and [f["frame"] for f in x["native_frames"]]==[1,8,16] for x in d["probe_events"])
order=["clear-grass-6m-first-postdraw","clear-grass-6m","overcast-grass-6m","clear-grass-2m","clear-courtyard"]
assert [x["id"] for x in d["views"]]==order
rows={x["id"]:x for x in d["views"]}
for i,n in enumerate(order):
 r=rows[n];file=out/(n+".png")
 assert r["size"]==[1280,700] and Image.open(file).size==(1280,700) and sha(file)==r["png_sha256"]
 assert r["viewport_scale"]==1 and r["fov"]==72 and r["msaa"]==0 and r["historical_visual_only"] and r["clock"]["paused"]
 assert r["settle_frames"]==(1 if i==0 else 16) and len(r["wall_frame_samples_ms"])==r["settle_frames"] and r["first_postdraw_not_stable_comparator"]==(i==0)
 assert all(v>0 for v in r["wall_frame_samples_ms"]) and r["timing_software_not_gpu_ms"] and r["capture_wall_ms"]>=0 and r["native_elapsed_wall_ms"]>=d["new_source_wall_ms"]
 assert r["tree_light"]["actual_material_slots"]==44
 assert r["actual_lighting"]["fixture_count"]==45 and r["actual_lighting"]["source_count"]==75 and r["actual_lighting"]["primary_shadow_enabled"] and r["actual_lighting"]["primary_energy"]>0
 if i:assert r["native_elapsed_wall_ms"]>=rows[order[i-1]]["native_elapsed_wall_ms"]
 if n in gl["views"]:
  g=gl["views"][n];m=r["archived_match"]
  assert m["matched_reference"] and not m["faults"] and m["gl_png_sha256"]==g["png_sha256"] and m["gl_id"]==g["gl_id"] and not m["pure_renderer_attribution_claimed"]
  assert r["camera"]==g["camera"] and r["clock"]==g["clock"] and r["size"]==g["size"] and r["fov"]==g["fov"] and r["msaa"]==g["msaa"] and r["viewport_scale"]==g["scale"]
  s=r["actual_weather"]["source_sample"];assert all(s[k]==v for k,v in g["weather"].items())
  native_fields(r["actual_lighting"]["archived_source_sun"],g["sun"])
  native_fields(r["actual_lighting"]["archived_source_environment"],g["environment"])
 else:assert r["archived_match"]["not_comparator"]
assert rows[order[0]]["camera"]==rows[order[1]]["camera"]==rows[order[2]]["camera"]
def identity_result(r):
 x=r["vegetation_identity"];e=gl["vegetation_identity_reference"]
 assert x["static_source_paths_not_GPU_texture_readbacks"] and not x["pure_renderer_attribution_claimed"] and not x["far_registry"]["actual_screen_pixel_owner_mask"]
 cal=x["calathea"];tree=x["island02_6m"];far=x["far_registry"]
 # Independently check success claims using exact archived static properties.
 for actual,expected,key in [(cal["batches"],e["calathea_batches"],"name"),(tree["slots"],e["island02_6m_slots"],"surface")]:
  if len(actual)==len(expected):
   actual=sorted(actual,key=lambda a:a[key]);expected=sorted(expected,key=lambda a:a[key])
   if (cal if key=="name" else tree)["static_source_identity_match"]:
    for a,b in zip(actual,expected):
     assert set(a)==set(b)|({"child_mesh_origin"} if key=="surface" else set()) and all(a[k]==v for k,v in b.items() if k!="material")
     if key=="surface":assert a["child_mesh_origin"]==e["island02_6m_child_mesh_origin_string"]
     native_fields(a["material"],b["material"])
 if cal["static_source_identity_match"]:assert cal["selection_sha256"]==e["calathea_selection_sha256"] and len(cal["batches"])==2 and not cal["faults"]
 if tree["static_source_identity_match"]:
  pin=e["island02_6m_logical_owner"];actual=tree["logical_owner"]
  assert actual["index"]==pin["index"]==6 and actual["species"]==pin["species"] and actual["height"]==pin["height"] and actual["high"] is pin["high"]
  assert len(actual["root"])==3 and [f32(x) for x in actual["root"]]==[f32(x) for x in pin["root"]]
  assert abs((actual["yaw"]-pin["yaw"]+math.pi)%(2*math.pi)-math.pi)<.0001 and actual["wrapped_yaw_delta"]<.0001
  assert tree["active_scene"]==e["island02_6m_source_scene"] and tree["active_lod"]=="near" and tree["root_count"]==1 and len(tree["slots"])==3 and not tree["faults"]
 a=sorted(json.dumps(v,sort_keys=True) for v in far["materials"]);b=sorted(json.dumps(v,sort_keys=True) for v in e["far_registry"])
 assert far["static_source_identity_match"]==(a==b) and far["source_count"]==len(far["materials"])
 return {k:x[k]["static_source_identity_match"] for k in ("calathea","island02_6m","far_registry")}
owner_matches={n:identity_result(rows[n]) for n in ("clear-grass-6m","overcast-grass-6m")}
assert all(all(x.values()) for x in owner_matches.values()),"static vegetation source identity mismatch: matched raw pair retained; no renderer attribution"
assert d["native_total_wall_ms"]>=rows[order[-1]]["native_elapsed_wall_ms"]>=d["new_source_wall_ms"]
score={"scope":"actual normal-New native Mobile vegetation visual baseline; manual review only","matched_camera_time_source_light_views":[n for n in order if n in gl["views"]],"static_vegetation_source_identity_matches":owner_matches,"pixel_owner_masks_not_captured":True,"first_postdraw_not_comparator":order[0],"unmatched_courtyard_context_only":order[-1],"new_source_wall_ms":d["new_source_wall_ms"],"native_total_wall_ms":d["native_total_wall_ms"],"actual_capture_wall_ms":{n:rows[n]["capture_wall_ms"] for n in order},"actual_native_frame_wall_samples_ms":{n:rows[n]["wall_frame_samples_ms"] for n in order},"source_27_exact":True,"actual_1003_static_colliders_45_fixtures_75_lights":True,"same_world_source_restored":True,"locked_grass_sky_A55":True,"terrain_backends_differ_not_pure_renderer_comparison":True,"visual_acceptance_not_claimed":True,"save_continue_not_tested":True,"physical_Android":False,"hardware_FPS":False,"production_promotion":False}
(out/"vegetation-native-score.json").write_text(json.dumps(score,indent=2)+"\n")
print("A151_VEG_NATIVE_BASELINE_MATCHED_SOURCE_TECHNICAL_PASS_MANUAL_VISUAL_REVIEW_REQUIRED")
