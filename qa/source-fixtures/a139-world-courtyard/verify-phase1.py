import hashlib,json,pathlib,sys
from PIL import Image
p=pathlib.Path(sys.argv[1]);read=lambda n:json.loads((p/n).read_text())
proof=read("proof.json");watch=read("watchdog.json");r=read("world-source-receipt.json");phys=read("physical-source.json")
assert watch["exit_code"]==0 and watch["watchdog"] is None and watch["actual_marker"] and watch["proof_exists"]
assert proof["actual_world"] and proof["source_only"] and not proof["candidate_executed"] and not proof["visual_acceptance"] and proof["scenario"]=="daylight"
assert all(proof[x] for x in ("geometry_preserved","a55_preserved","physical_preserved","source_material_restored","probe_mask_restored","probe_update_restored","camera_parity"))
assert proof["source_receipt_sha256"]==hashlib.sha256((p/"world-source-receipt.json").read_bytes()).hexdigest()
assert r["actual_world"] and not r["fixture_not_world"] and r["tile_world"]==[-92,-109,38,50] and abs(r["base_y"]-.04)<1e-4
assert r["roles"]["grass_height"]["path"].endswith("/courtyard-ground/Grass005/displacement.jpg") and len(r["roles"])==17
assert r["material_receipt"]["count"]==27 and r["source_shader_sha256"]=="f4e3780f22b81b6ebdc594d93af21d516f31a2150539bb278f26611297ddbcc7"
assert all(len(x["raw_sha256"])==64 and len(x["decoded_mip_sha256"])==64 and x["bytes"]>0 for x in r["roles"].values())
assert len(r["runtime_source_payloads"])==2
for row in r["runtime_source_payloads"].values():
    b=(p/row["filename"]).read_bytes()
    assert len(b)==row["bytes"] and hashlib.sha256(b).hexdigest()==row["sha256"]
assert phys["source"]["fixtures"]==45 and phys["source"]["facade"]["all_wall_surfaces_exact_material"] and phys["source"]["a57_visible"] and any(x.get("is_a57") for x in phys["rays"])
shots=proof["shots"];assert [x["tag"] for x in shots]==["original-probe-on","original-probe-off","source-owner-magenta","original-restored"]
assert len({x["camera"] for x in shots})==1 and len({x["clock"] for x in shots})==1
images={}
for shot in shots:
    f=p/(shot["tag"]+".png")
    assert Image.open(f).size==(1280,700) and shot["frames_observed"]>=4 and shot["size"]==[1280,700]
    images[f.name]={"bytes":f.stat().st_size,"sha256":hashlib.sha256(f.read_bytes()).hexdigest()}
roi=read("actual-world-roi-diagnostics.json")
assert roi["original_probe"]["source_owner_roi_pixels"]>0
(p/"actual-png-receipt.json").write_text(json.dumps({"diagnostic_only":True,"visual_acceptance_pending":True,"images":images},indent=2)+"\n")
(p/"STATUS.txt").write_text("CAPTURED: native FarmLife Rev07 actual source receipt only. Phase2 requires exact source role receipt and R2 tiny-pass then review; no visual, gameplay or export acceptance.\n")
print("A139_ACTUAL_WORLD_PHASE1_VERIFIED",len(images),"captures / 17 roles / protected A57+A55")
