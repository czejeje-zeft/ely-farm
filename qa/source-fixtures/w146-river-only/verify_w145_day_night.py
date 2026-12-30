"""Verify both actual river A/B captures at same camera across weather/time.

Object IDs differ across isolated processes: compare stable identities/dimensions,
not ephemeral instance IDs. Each route already attests exact within-run transforms,
collision shapes, all source uniforms and source material restoration.
"""
import json, pathlib, hashlib, sys
out=pathlib.Path(sys.argv[1])
def read(s,n):return json.loads((out/("river-"+s)/n).read_text())
scenarios=("daylight","night")
proof={s:read(s,"proof.json") for s in scenarios}
source={s:read(s,"water-source-receipt.json") for s in scenarios}
protected={s:read(s,"protected-source.json") for s in scenarios}
roi={s:read(s,"actual-water-roi-diagnostic.json") for s in scenarios}
for s,(cloud,ghi) in zip(scenarios,((13.5,794.),(98.,0.))):
 p=proof[s];r=source[s];q=roi[s];z=protected[s]
 assert p["only_river_candidate"] and p["non_target_materials_exact"]==7 and r["only_river_candidate"] and r["target_owner_id"]==5
 assert p["actual_world"] and p["qa_only"] and p["scenario"]==s and p["site"]=="river"
 assert abs(p["weather_sample"]["cloud_cover_pct"]-cloud)<=.01
 assert abs(p["weather_sample"]["solar_wm2"]-ghi)<=.01
 assert r["source_sky_shader_sha256"]=="3e31234660d948271526e01f79a9eec137bf0d7d14b8ec8907728e6f29e99e1f"
 assert len(r["rows"])==8 and r["source_bank_bounds"][5]["plan_bounds"]==[427.,-500.,20.,1250.]
 assert z["water_owners"]==8 and z["bank_colliders"]==5 and len(z["fish_regions"])==len(z["sluices"])==5 and z["fixtures"]==45
 assert q["owner_pixels"]>200 and q["scenario"]==s and q["source_target"]=="river"
 for f,h in q["image_sha256"].items():assert hashlib.sha256((out/("river-"+s)/(f+".png")).read_bytes()).hexdigest()==h
 assert not p["visual_acceptance"] and p["no_new_probe"] and p["no_new_planar"]
a,b=map(proof.get,scenarios)
assert a["shots"][0]["camera"]==b["shots"][0]["camera"],"cross-scenario camera mismatch"
assert a["shots"][0]["game_ms"]!=b["shots"][0]["game_ms"]
for k in ("bank_colliders","fish_regions","sluices","water_owners","fixtures","goods_sha256","inventory_sha256"):
 assert protected["daylight"][k]==protected["night"][k],k
for k in ("source_sky_shader_sha256","source_owner_count","sky_textures","shared_wave","shared_flow"):
 assert source["daylight"][k]==source["night"][k],k
for group in ("rows","source_bank_bounds"):
 assert [{k:v for k,v in row.items() if k not in ("mesh_id","source_uniforms","path")} for row in source["daylight"][group]]==[{k:v for k,v in row.items() if k not in ("mesh_id","source_uniforms","path")} for row in source["night"][group]],group
summary={"scope":"actual R5 river at daylight and night; matched native A/B per scene, same camera across scenarios; not visual acceptance","same_camera":a["shots"][0]["camera"],"source_sky_sha256":source["daylight"]["source_sky_shader_sha256"],"source_20m_bank_plan_preserved":True,"source_8_water_owners":True,"five_fish_regions_and_sluices_preserved":True,"collision_and_geometry_identity_preserved_within_each_run":True,"source_material_restore_verified":True,"no_new_probe_or_planar":True,"shader_time_unfrozen":True,"visual_acceptance":False,"roi":roi}
(out/"W146-paired-actual-review.json").write_text(json.dumps(summary,indent=2)+"\n")
print("W146_ACTUAL_RIVER_ONLY_DAY_NIGHT_MATCHED_AB_CAPTURED_REVIEW_REQUIRED")
