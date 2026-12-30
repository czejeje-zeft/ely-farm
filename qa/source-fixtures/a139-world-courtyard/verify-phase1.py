import hashlib,json,pathlib,sys
from PIL import Image
p=pathlib.Path(sys.argv[1]);scenario=sys.argv[2];assert scenario in ("daylight","night","overcast");read=lambda n:json.loads((p/n).read_text())
proof=read("proof.json");watch=read("watchdog.json");r=read("world-source-receipt.json");phys=read("physical-source.json")
assert watch["exit_code"]==0 and watch["watchdog"] is None and watch["actual_marker"] and watch["proof_exists"]
assert proof["actual_world"] and proof["source_only"] and not proof["candidate_executed"] and not proof["visual_acceptance"] and proof["scenario"]==scenario
assert all(proof[x] for x in ("geometry_preserved","a55_preserved","physical_preserved","source_material_restored","probe_mask_restored","probe_update_restored","camera_parity"))
assert proof["source_receipt_sha256"]==hashlib.sha256((p/"world-source-receipt.json").read_bytes()).hexdigest()
assert r["actual_world"] and not r["fixture_not_world"] and r["tile_world"]==[-92,-109,38,50] and abs(r["base_y"]-.04)<1e-4
assert r["actual_world_source_mapping_complete"] and r["candidate_mapping_ready"] and r["grass_height_source_overwrite_expected"] and r["expected_bound_classification"]
assert r["roles"]["grass_height"]["path"]=="assets/generated/pasture-a22/Grass001-displacement.jpg" and len(r["roles"])==17
assert len(r["samplers"])==27 and len(r["unresolved_samplers"])==0 and not r["unbound_samplers"]
assert {k for k,v in r["samplers"].items() if v["kind"]=="runtime_generated"}=={"lawn_coverage125","lawn_pbr125"}
assert sum(x["kind"]=="raw_file" for x in r["samplers"].values())==25
for name,row in r["samplers"].items():
    if row["kind"]=="raw_file":
        assert row["path"].startswith("assets/generated/") and len(row["raw_sha256"])==64 and len(row["decoded_mip_sha256"])==64 and row["bytes"]>0 and row["decoded_bytes"]>0
    elif row["kind"]=="unbound_renderer_default_white":
        assert name in ("grass_ao","grass_rough") and not row["raw_file"] and "raw_sha256" not in row and "decoded_mip_sha256" not in row and not row["path"]
        assert row["material_parameter_null"] and row["shader_default_texture_null"] and row["rgba"]==[1,1,1,1] and row["engine_source_sha256"]=="612933ea6fcadb265f5b719f0cd8fc56051af6cce466d495996e69e171f3e99f"
        assert row["qualifiers"]=="filter_linear_mipmap_anisotropic,repeat_enable"
    else:assert row["kind"]=="runtime_generated"
assert r["roles"]["grass_rough"]["path"]=="assets/generated/pasture-a22/Grass001-roughness.jpg"
assert sum(x["kind"]=="raw_file" for x in r["roles"].values())==17
prior_file=pathlib.Path(__file__).with_name("observed-actual-material-samplers.json")
prior=json.loads(prior_file.read_text())
assert prior["prior_native_receipt_sha256"]=="5bf373729a8a136c8254ed45051fced17ba76a3a9b1e838bc732926a40c525f7"
assert r["samplers"]==prior["samplers"],"observed actual R2 native raw/decoded source texture fingerprint changed"
state=read("state-source-restored.json")
assert state["ok"] and not state["changed_fields"] and all(state["flags"].values()) and all(state["field_equal"].values())
assert r["roles"]["ground_macro"]["size"]=="(2048, 1280)" and r["roles"]["ground_macro"]["format"]==17 and r["roles"]["ground_macro"]["mips"]==11 and r["roles"]["ground_macro"]["decoded_bytes"]==1747672 and r["roles"]["ground_macro"]["decoded_mip_sha256"]=="4b1dd9e7c153129a619a8c9c769fb6c2ad81690d06a26d273b06dd9f952973ea"
assert r["material_receipt"]["count"]==27 and r["source_shader_sha256"]=="f4e3780f22b81b6ebdc594d93af21d516f31a2150539bb278f26611297ddbcc7"

assert len(r["runtime_source_payloads"])==2
for row in r["runtime_source_payloads"].values():
    b=(p/row["filename"]).read_bytes()
    assert len(b)==row["bytes"] and hashlib.sha256(b).hexdigest()==row["sha256"]
assert phys["source"]["fixtures"]==45 and phys["source"]["facade"]["all_wall_surfaces_exact_material"] and phys["source"]["a57_visible"] and any(x.get("is_a57") for x in phys["rays"]) and any(x.get("is_physical_road") for x in phys["rays"])
shots=proof["shots"];assert [x["tag"] for x in shots]==["original-probe-on","original-probe-off","source-owner-magenta","original-restored"]
assert len({x["camera"] for x in shots})==1 and len({x["clock"] for x in shots})==1
images={}
for shot in shots:
    f=p/(shot["tag"]+".png")
    assert Image.open(f).size==(1280,700) and shot["frames_observed"]>=4 and shot["size"]==[1280,700] and shot["msaa_3d"]==0
    images[f.name]={"bytes":f.stat().st_size,"sha256":hashlib.sha256(f.read_bytes()).hexdigest()}
roi=read("actual-world-roi-diagnostics.json")
assert roi["original_probe"]["source_owner_roi_pixels"]>0
(p/"actual-png-receipt.json").write_text(json.dumps({"diagnostic_only":True,"visual_acceptance_pending":True,"images":images},indent=2)+"\n")
(p/"STATUS.txt").write_text("CAPTURED: native FarmLife Rev07 actual source receipt only. Phase2 requires exact source role receipt and R2 tiny-pass then review; no visual, gameplay or export acceptance.\n")
print("A139_ACTUAL_WORLD_PHASE1_VERIFIED",len(images),"captures / 27 exact observed native samplers / 17 raw roles / protected A57+roads+A55")
