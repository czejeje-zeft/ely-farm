import hashlib,json,pathlib,sys
from PIL import Image
p=pathlib.Path(sys.argv[1]);ref=pathlib.Path(sys.argv[2]);scenario=sys.argv[3]
sha=lambda f:hashlib.sha256(f.read_bytes()).hexdigest()
read=lambda n:json.loads((p/n).read_text())
proof=read("proof.json");watch=read("watchdog.json");source=read("world-source-receipt.json");prior=json.loads(ref.read_text());phys=read("physical-source.json");binding=read("binding.json");r1=read("pilot-r1-source-receipt.json");r2=read("pilot-r2-source-receipt.json")
assert scenario in ("daylight","night") and proof["scenario"]==scenario and not proof["source_only"] and proof["actual_world"] and proof["candidate_non_equivalent"] and not proof["visual_acceptance"]
assert watch["exit_code"]==0 and watch["watchdog"] is None and watch["actual_marker"] and watch["proof_exists"]
assert source["source_contract"]==prior["source_contract"] and source["contract_sha256"]==prior["contract_sha256"] and binding["world_source_receipt_sha256"]==sha(ref) and binding["world_source_contract_sha256"]==source["contract_sha256"]
assert all(proof[x] for x in ("geometry_preserved","physical_preserved","a55_preserved","source_material_restored","probe_mask_restored","probe_update_restored","camera_parity"))
for stage in ("candidate-installed","candidate-restored"):
    state=read("state-"+stage+".json");assert state["ok"] and not state["changed_fields"] and all(state["flags"].values()) and all(state["field_equal"].values())
lod=read("vehicle-lod-settle.json")
assert lod["ok"] and lod["tree_paused"] and lod["exact_snapshot_stable"] and lod["exact_owner_metrics_stable"] and not lod["owner_failures"]
assert lod["camera_exact"] and lod["probe_pose_exact"] and lod["initial_collision_sha256"]==lod["stable_collision_sha256"]
assert lod["exact_direct_rays_stable"] and lod["stable_rays"]==phys["rays"]==lod["initial_rays"] and not lod["existing_mesh_changes"] and not lod["prebaseline_nonmesh_drift"]
assert lod["stable_mesh_count"]==lod["initial_mesh_count"]+len(lod["added_mesh_records"])
assert lod["elapsed_ms"]<=lod["timeout_ms"] and lod["timeout_ms"]==90000 and lod["post_drain_process_frames"]==4
assert lod["final"]["broker_count"]==lod["final"]["broker_tasks"]==lod["final"]["pending_low_requests"]==0
assert lod["stable_mesh_count"]==phys["source"]["visual_mesh_count"] and lod["stable_mesh_sha256"]==phys["source"]["visual_geometry_sha256"] and lod["stable_collision_sha256"]==phys["source"]["collision_identity_sha256"]
assert set(lod["final"]["owners"])=={"desert-performance-pickup","flagship-luxury-saloon","grand-touring-bike","jump-dirt-bike","luxury-suv","race-sport-bike"}
for name,row in lod["final"]["owners"].items():
    assert row["pending_low_requests"]==0 and row["lod"]==row["desired_lod"] and row["load_failures"]==lod["initial"]["owners"][name]["load_failures"]
assert phys["source"]["fixtures"]==45 and phys["source"]["facade"]["all_wall_surfaces_exact_material"] and phys["source"]["a57_visible"] and any(x.get("is_a57") for x in phys["rays"]) and any(x.get("is_physical_road") for x in phys["rays"])
assert proof["physical_after"]==phys["rays"]
c=proof["candidate"];assert c["ok"] and c["collision_disabled"] and c["protected_a57_control_holes"] and c["candidate_not_equivalent"] and c["regions"]==4 and c["texture_count"]==3
m=c["metrics"];assert m["native_control_mask_iou"]==1 and m["false_positive"]==m["false_negative"]==0 and m["true_positive"]==m["expected_grid_points"]==r1["counts"]["visible"] and m["visible_road_control_points"]==r1["counts"]["visible_road"]>0
assert m["road_control_id_mismatches"]==m["road_base_height_mismatches"]==m["nonroad_control_id_mismatches"]==0
if source["relief_strength"]==0:
    assert abs(m["height_min_m"]-source["base_y"])<1e-6 and abs(m["height_max_m"]-source["base_y"])<1e-6
assert c["height_sha256"]==r2["r1_height_sha256"]==r1["outputs"]["height.rf"] and c["control_sha256"]==r2["r1_control_sha256"]==r1["outputs"]["control.rf"] and r2["r1_geometry_unchanged"]
assert r2["world_source_receipt_sha256"]==sha(ref) and r1["world_source_receipt_sha256"]==sha(ref) and r1["road_underlay_base_y_only"] and r1["actual_source_relief_strength"]==source["relief_strength"]
assert r2["blend_sharpness"]==.12 and r2["grass_linear_luminance_desaturation"]==.18 and r2["macro_variation_enabled"] is False
shots=proof["shots"];assert [x["tag"] for x in shots]==["original-probe-on","original-probe-off","source-owner-magenta","alternate-probe-on","alternate-probe-off","original-restored"]
assert len({x["camera"] for x in shots})==1 and len({x["clock"] for x in shots})==1
images={}
for shot in shots:
    f=p/(shot["tag"]+".png");assert Image.open(f).size==(1280,700) and shot["frames_observed"]>=4 and shot["size"]==[1280,700] and shot["msaa_3d"]==0
    images[f.name]={"bytes":f.stat().st_size,"sha256":sha(f)}
roi=read("actual-world-roi-diagnostics.json");assert roi["original_probe"]["source_owner_roi_pixels"]>0
(p/"actual-png-receipt.json").write_text(json.dumps({"actual_candidate_diagnostic":True,"visual_acceptance_pending":True,"images":images},indent=2)+"\n")
(p/"STATUS.txt").write_text("CAPTURED: actual source-bound courtyard R2 non-equivalent color/roughness pilot; visual review required, no world migration, live wetness or Android acceptance.\n")
print("A139_ACTUAL_WORLD_PHASE2_VERIFIED",scenario,"6 captures; exact A57+road state; review required")
