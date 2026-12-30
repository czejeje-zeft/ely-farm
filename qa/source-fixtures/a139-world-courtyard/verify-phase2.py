import hashlib,json,pathlib,sys
from PIL import Image
import numpy as np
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
c=proof["candidate"];assert c["ok"] and c["collision_disabled"] and c["protected_a57_core_control_holes"] and c["protected_a57_visual_underlap_only"] and c["candidate_not_equivalent"] and c["regions"]==4 and c["texture_count"]==3
m=c["metrics"];assert m["native_control_mask_iou"]==1 and m["false_positive"]==m["false_negative"]==0 and m["true_positive"]==m["expected_grid_points"]==r1["counts"]["visible"] and m["visible_road_control_points"]==r1["counts"]["visible_road"]>0
assert m["road_control_id_mismatches"]==m["road_base_height_mismatches"]==m["nonroad_control_id_mismatches"]==0
assert source["relief_strength"]==0 and m["true_positive"]==4237
assert m["exterior_grid_points"]==r1["counts"]["visible_exterior"]==3745 and m["protected_boundary_underlay_vertices"]==r1["counts"]["protected_boundary_underlay"]==250 and m["protected_inner_underlay_vertices"]==r1["counts"]["protected_inner_underlay"]==242 and m["protected_core_visible_vertices"]==0 and m["visible_nonroad_control_points"]==4094
assert m["outer_full_cells"]==r1["counts"]["exterior_full_cells"]==3694 and m["outer_cells_missing_corners"]==r1["counts"]["exterior_missing_corner_cells"]==0
assert m["underlay_height_mismatches"]==0 and abs(m["exterior_height_min_m"]-source["base_y"])<1e-6 and abs(m["exterior_height_max_m"]-source["base_y"])<1e-6 and abs(m["underlay_height_max_m"]-source["base_y"])<1e-6 and abs(m["underlay_height_min_m"]-(source["base_y"]-.002))<1e-6
assert m["min_visual_clearance_m"]>=.0005 and abs(m["a57_visual_y_min"]-source["protected_a57_visual_owner"]["visual_floor_min_y"])<1e-6 and abs(m["a57_base_mesh_y_min"]-source["protected_a57_y_min"])<1e-6
assert r1["protected_underlap_policy"]==binding["protected_underlap_policy"] and r1["protected_underlap_policy"]["core_not_visible"] and r1["protected_underlap_policy"]["width_m"]==.5 and r1["protected_underlap_policy"]["inner_offset_below_base_m"]==.002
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
# Predeclared actual source-owner marker ROI / prior visible sky-colored seam.
im=lambda name:np.asarray(Image.open(p/(name+".png")).convert("RGB"),dtype=np.int16)
marker=im("source-owner-magenta");roi_mask=(marker[:,:,0]>150)&(marker[:,:,2]>150)&(marker[:,:,1]<80)&(marker[:,:,0]-marker[:,:,1]>70)&(marker[:,:,2]-marker[:,:,1]>70)
alt=im("alternate-probe-on");orig=im("original-probe-on");rgb=np.array([101,131,141],dtype=np.int16)
exact=int(np.all(alt==rgb,axis=2)[roi_mask].sum())
near=int(np.all(np.abs(alt-rgb)<=2,axis=2)[roi_mask].sum())
gray_before=int(np.all(orig==96,axis=2)[roi_mask].sum());gray_after=int(np.all(alt==96,axis=2)[roi_mask].sum())
measurement={"scenario":scenario,"source_owner_roi_pixels":int(roi_mask.sum()),"gray96_before":gray_before,"gray96_after":gray_after,"seam_rgb":[101,131,141],"seam_exact_roi_pixels":exact,"seam_near2_roi_pixels":near,"prior_R4_day_seam_exact_roi_pixels":11136,"threshold_exact_roi_pixels":100,"threshold_near2_roi_pixels":200,"daylight_only_seam_visual_gate":True,"night_visual_seam_not_testable_dark":scenario=="night"}
(p/"seam-coverage.json").write_text(json.dumps(measurement,indent=2)+"\n")
assert gray_after<=100,"residual flat gray source visual defect"
if scenario=="daylight":
    # Fixed historical R4 actual seam mask prevents a changed sky/fog hue
    # from evading RGB threshold. Compare both probe states at identical pose.
    old_path=pathlib.Path(__file__).with_name("prior-r4-daylight-gap-mask.json")
    old=json.loads(old_path.read_text());assert old["source_run"]==52674141518 and old["size"]==[1280,700] and shots[0]["camera"]==old["prior_camera"]
    old_mask=np.zeros(roi_mask.shape,dtype=bool)
    for y,x0,x1 in old["rle_row_x0_x1_exclusive"]:
        assert 0<=y<700 and 0<=x0<x1<=1280;old_mask[y,x0:x1]=True
    assert int(old_mask.sum())==old["prior_exact_roi_count"]==11136 and hashlib.sha256(old_mask.astype(np.uint8).tobytes()).hexdigest()==old["prior_mask_sha256"]
    def largest4(mask):
        cells=set(map(tuple,np.argwhere(mask)));largest=0
        while cells:
            todo=[cells.pop()];count=0
            while todo:
                y,x=todo.pop();count+=1
                for q in ((y-1,x),(y+1,x),(y,x-1),(y,x+1)):
                    if q in cells:cells.remove(q);todo.append(q)
            largest=max(largest,count)
        return largest
    def gap_flat(a):
        pad=np.pad(a,((1,1),(1,1),(0,0)),mode="edge")
        lo=a.copy();hi=a.copy()
        for dy in range(3):
            for dx in range(3):
                q=pad[dy:dy+700,dx:dx+1280]
                np.minimum(lo,q,out=lo);np.maximum(hi,q,out=hi)
        flat=old_mask&(np.max(hi-lo,axis=2)<=2)
        return {"flat_count":int(flat.sum()),"largest4connected":largest4(flat),"exact_roi":int(np.all(a==rgb,axis=2)[roi_mask].sum()),"near_roi":int(np.all(np.abs(a-rgb)<=2,axis=2)[roi_mask].sum())}
    fixed={n:gap_flat(im(n)) for n in ("original-probe-off","alternate-probe-on","alternate-probe-off")}
    measurement["fixed_historical_mask_pixels"]=11136;measurement["fixed_mask_flatness"]=fixed;measurement["flat_count_limit"]=old["future_threshold_flat_count"];measurement["flat_component_limit"]=old["future_threshold_flat_largest_component"]
    (p/"seam-coverage.json").write_text(json.dumps(measurement,indent=2)+"\n")
    for key in ("alternate-probe-on","alternate-probe-off"):
        v=fixed[key]
        assert v["exact_roi"]<=100 and v["near_roi"]<=200 and v["flat_count"]<=200 and v["largest4connected"]<=100,"actual daylight A57 seam residual (color/flat connected patch) exceeds predeclared tolerance"

(p/"actual-png-receipt.json").write_text(json.dumps({"actual_candidate_diagnostic":True,"visual_acceptance_pending":True,"images":images},indent=2)+"\n")
(p/"STATUS.txt").write_text("CAPTURED: actual source-bound courtyard R2 non-equivalent color/roughness pilot; visual review required, no world migration, live wetness or Android acceptance.\n")
print("A139_ACTUAL_WORLD_PHASE2_VERIFIED",scenario,"6 captures; exact A57+road state; review required")
