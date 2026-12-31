"""Strict actual evidence gate; successful diagnostics are not visual acceptance."""
import json,pathlib,sys
p=pathlib.Path(sys.argv[1])
r=json.loads((p/"vegetation-gl-world.json").read_text())
s=json.loads((p/"shared-vegetation-policy-review.json").read_text())
assert r["actual_backend"]=="gl_compatibility" and r["normal_new"] and r["no_rain_replay"] and r["save_continue_not_retested"]
assert r["shared_policy_candidate_not_visual_acceptance"]
assert r["far_normal_oracle_unverified"] and r["far_physical_acceptance_held"]
assert r["exact_protected_state_restored"] and r["actual_unstaged_live_restore_verified"]
assert r["initial_protected"]==r["final_protected"]
assert r["initial_protected"]["collision"]["count"]==1003 and r["initial_protected"]["fixtures"]==45 and r["initial_protected"]["source_light_count"]==75
assert r["actual_unstaged_live_clock_receipt"]["no_save"] and r["actual_unstaged_live_clock_receipt"]["advanced_ms"]>r["actual_unstaged_live_clock_receipt"]["restored_ms"]
assert all(s["checks"].values()),s["checks"]
for phase in ["clear","overcast","moon-down"]:
    x=r["actual_a55_post_pose_"+phase]
    assert x["same_snapshot"] and x["same_clock"] and x["same_camera"]
    assert x["camera_refresh_after"]==x["camera_refresh_before"]+1 and 0<x["real_process_frames"]<=90
    assert x["post_pose_actual"]["metrics"]["fixture_count"]==45 and x["post_pose_actual"]["metrics"]["sources"]==75
    assert x["sample_id"]==r["authority_"+phase]["receipt"]["sample_id"]==s["stages"][phase]["snapshot"]["sample_id"]
    for phase_mode in ["C-calibrated"]+(["B-source"] if phase!="moon-down" else []):
        q=r["stages"][phase][phase_mode]
        assert all("failure" not in a for a in q["far"]) and len(q["far"])>0
        for a in q["far"]:
            assert a["actual_lod_state"]==2 and a["actual_view"] in range(4)
            assert a["actual_owner_instance_id"] and a["actual_card_instance_id"] and a["source_material_zero_emission"] and a["normal_oracle_unverified"]
            assert a["actual_shader_path"]=="res://family_card_world_light_v1.gdshader" and a["actual_shader_sha256"]=="5d945bacec049e04ce9831ed5881175ef8c0d844ff54f3cc5efba243730442a0"
            assert a["registry"]["policy"]["emission"]==0 and a["registry"]["policy"]["source"].endswith(("island_tree_02-eco.glb","island_tree_02-detail.glb"))
            assert a["pooled_far_mask_not_per_instance"]
        assert all(any(a["active"] and a["tier"]==tier for a in q["near_mid"]) for tier in ["near","mid"])
print("COMMON_VEGETATION_REPRESENTATIVE_ACTUAL_TECHNICAL_EVIDENCE_PASS_NO_VISUAL_ACCEPTANCE")
