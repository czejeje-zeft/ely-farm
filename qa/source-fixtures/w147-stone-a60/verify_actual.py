"""Require actual physics support both conditions and paired full-resolution screenshots; no visual acceptance."""
import json,pathlib,hashlib,sys
from PIL import Image
p=pathlib.Path(sys.argv[1])
def read(n):return json.loads((p/n).read_text())
r=read("proof.json");w=read("watchdog.json");restore=read("weather-restoration.json");dry=read("dry-proof.json")
assert r["actual_world"] and r["qa_only"] and not r["visual_acceptance"] and not r["full_scan"] and r["source_restored"]
assert r["source_centers_preserved"]==r["physical_collision_objects_preserved"]==19 and r["candidate_subset_indices"]==[8,9,10]
assert r["source_grass_sky_unchanged_within_pairs"] and r["grass_clipping_visual_review_required"] and r["wet_source"] and r["dry_source"]
assert restore["dry_restored"] and restore["same_exact_source_state"] and restore["all_19_originals_restored"] and restore["state"]==dry["source_state"]
assert w["exit_code"]==0 and w["watchdog"] is None and w["marker"] and w["proof_exists"]
receipts={}
for mode,suffix in (("dry",""),("wet","-wet")):
 b=read("source-binding"+suffix+".json");s=read("actual-support"+suffix+".json");h=read("weather-source"+suffix+".json")
 assert b["source_glb_sha"]=="657e267426cc57ba4caf34a18b78c5f3dd552689b044062ae4c368c55207ce98" and b["source_centers"]==b["source_collision_bodies"]==b["source_visual_count"]==19
 assert b["target_indices"]==[8,9,10] and b["candidate_count"]==3 and len(b["physical_body_receipt"])==19
 assert [q["tris"] for q in b["candidate_meshes"]]==[2748,2472,2748]
 assert s["actual_native_physics_and_mesh_rays"] and s["sample_count"]==183 and len(s["samples"])==183
 sep=s["actual_projected_neighbor_separation"];assert sep["pair_count"]==51 and len(sep["pairs"])==51 and sep["minimum_gap_m"]>=.005
 for i in [8,9,10]:
  rows=[x for x in s["samples"] if x["center"]==i];assert [x["sample"] for x in rows]==list(range(61))
  assert all(x["ray_body_id"]==b["physical_body_receipt"][i]["id"] for x in rows)
 for x in s["samples"]:
  assert x["abs_error_m"]<=.005 and abs(x["visual_top_y"]-x["physical_y"])<=.005
  assert x["visual_top_y"]-x["ground_y"]>=.005 and x["visual_bottom_y"]-x["ground_y"]<=.005
 assert s["max_abs_top_error_m"]<=.005 and s["min_top_above_ground_m"]>=.005 and s["max_bottom_above_ground_m"]<=.005
 assert h["condition"]==mode and len(h["source_moisture_replay"])==72 and h["source_model_replay_not_measured_soil"]
 sample=h["historical_sample"];ms=h["observed_model_state"];assert ms["ponding"]<=.12
 if mode=="dry":assert sample["cloud_cover_pct"]==13.5 and sample["solar_wm2"]==794 and sample["rain_mm_per_hr"]==0 and ms["saturation"]<=.12
 else:assert sample["cloud_cover_pct"]==72 and sample["solar_wm2"]==408 and abs(sample["rain_mm_per_hr"]-1.2)<.01 and .55<=ms["saturation"]<=.60
 receipts[mode]={"support":s["max_abs_top_error_m"],"moisture":ms,"body_receipt":b["physical_body_receipt"],"source_transforms":b["source_transforms"]}
assert receipts["dry"]["body_receipt"]==receipts["wet"]["body_receipt"] and receipts["dry"]["source_transforms"]==receipts["wet"]["source_transforms"]
views=[("dry-09m",.9),("dry-2m",2.),("dry-6m",6.),("wet-2m",2.)]
tags=[f"{v}-{mode}" for v,_ in views for mode in ("original","candidate","restored")]
assert [x["tag"] for x in r["shots"]]==tags and dry["shots"]==r["shots"][:9]
images={}
for i,(v,d) in enumerate(views):
 trio=r["shots"][i*3:(i+1)*3]
 assert len({x["camera"] for x in trio})==1 and len({x["game_ms"] for x in trio})==1
 assert all(abs(x["distance_m"]-d)<1e-6 and x["source_protected"] for x in trio)
 assert [x["candidate_active"] for x in trio]==[False,True,False]
assert r["shots"][3]["camera"]==r["shots"][9]["camera"],"wet camera differs from dry 2m"
for tag in tags:
 f=p/(tag+".png");im=Image.open(f);assert im.size==(1280,720)
 images[tag]=hashlib.sha256(f.read_bytes()).hexdigest()
summary={"actual_native_dry_and_wet_source":True,"candidate_subset_only":[8,9,10],"all_19_physical_source_preserved":True,"support_183_samples_max_error_m":{k:v["support"] for k,v in receipts.items()},"ground_contact_gate":True,"dry_views_m":[.9,2.,6.],"wet_views_m":[2.],"source_material_restored":True,"dry_weather_restored":True,"image_sha256":images,"visual_acceptance":False,"independent_grass_clipping_and_photoreal_review_required":True}
(p/"matched-review.json").write_text(json.dumps(summary,indent=2)+"\n")
print("W147_DRY_WET_ACTUAL_A60_183_SUPPORT_RAYS_PER_CONDITION_AND_MATCHED_VIEWS_REVIEW_REQUIRED")
