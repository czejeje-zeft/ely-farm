"""Focused actual native diagnostics. No visual acceptance or performance claim."""
import json,pathlib,sys,hashlib,subprocess
import numpy as np
from PIL import Image
out=pathlib.Path(sys.argv[1]); prior=pathlib.Path(sys.argv[2])
p=json.loads((out/"a151-proof.json").read_text()); q=json.loads((prior/"a151-proof.json").read_text())
names=["wet-combined-B","focused-film-only","focused-film-plus-pools","focused-owner-mask","focused-restored"]
assert p["focused_qa_only"] and p["focused_exact_restored"]
for k in ("actual_native","normal_menu_new_save_continue","canonical_goods_state_equal","forced_postapply_exact_rollback","visual_geometry_and_weather_parity","native_clock_staged_visual_only"):assert p[k]
assert p["mode"]=="grass+r5"
assert p["live_clock_later"]["elapsed_game_ms"]>p["live_clock_started"]["elapsed_game_ms"]
assert p["previsual_canonical_wetness"]==p["previsual_terrain_wetness"]
for k in ("new","continue"):
    g=p[k]; t=p[k+"_terrain"]
    assert g["requested"] and g["applied"] and g["mode"]=="grass+r5" and g["r5_terrain"]
    assert g["setup"]["near_owners"]==4 and g["setup"]["source_site_count"]==1677
    assert t["requested"] and t["applied"] and t["ok"] and t["source_geometry_and_collision_unchanged"]
    assert t["canonical_collision_count"]==q[k+"_terrain"]["canonical_collision_count"]==1003
    assert t["exact_r5_dry_binding"]==q[k+"_terrain"]["exact_r5_dry_binding"]=="de1d98fbe136dccf7af4377286ac41bf36a6a7e5253ff6126692e0d24c3b593d"
    assert t["native_grid"]["regions"]==4 and t["native_grid"]["texture_count"]==3 and t["native_grid"]["collision_disabled"]
    m=t["native_grid"]["metrics"]
    assert m["true_positive"]==4237 and m["outer_full_cells"]==3694 and not m["protected_core_visible_vertices"] and not m["outer_cells_missing_corners"]
assert p["actual_a57_roots"]["hits"]>=12 and p["actual_a57_roots"]["max_height_error_m"]<=.0005
assert p["actual_wet_weather"]==q["actual_wet_weather"]
views=p["views"];assert [v["id"] for v in views]==names
for v in views:
    assert v["camera"]==views[0]["camera"]==q["views"][-1]["camera"] and v["clock"]==views[0]["clock"] and v["weather"]==views[0]["weather"]
    assert v["fixtures"]==45 and v["photo_enabled"] and v["size"]==[1280,700] and v["msaa"]==0 and v["scale"]==1
    assert v["terrain_active"] and not v["source_tile_visible"] and abs(v["canonical_wetness"]-v["terrain_wetness"])<1e-6
assert p["focused_history"]["fine"]==q["wet_historical_moisture_replay"]["fine"]
assert p["focused_history"]["coarse"]==q["wet_historical_moisture_replay"]["coarse"]
for key in ("focused_micro_wetting","focused_micro_restoring"):
    r=p[key]; assert r["process_timer_wraps"]>0 and 0<r["elapsed_ms"]<30000 and r["frames"]
    end=r["frames"][-1];assert abs(end["base"]-r["expected"])<1e-6 and abs(end["near"]-r["expected"])<1e-6 and abs(end["mid"]-r["expected"])<1e-6
    assert any(f["timer"]<f["prev"] or (f["timer"]==0 and f["prev"]+f["delta"]>=.18) for f in r["frames"])
r=p["focused_reflection"];assert r["after"]>r["before"] and r["active"] and r["interval"]==.25
s=p["focused_surface_reads"]
for n in (names[0],names[1],names[2],names[-1]):assert s[n]["before"]==s[n]["after"]
init,film,full,restore=(s[n]["after"] for n in (names[0],names[1],names[2],names[-1]))
assert init==restore
assert film["a57"]==full["a57"] and film["a60"]==full["a60"]
assert all(abs(x["surface_wetness"]-p["focused_history"]["fine"]["dry_initial_final"]["saturation"])<1e-6 for x in full["a57"])
assert film["local_live_moisture"]==full["local_live_moisture"]==init["local_live_moisture"]
assert not film["reflection"]["active"] and full["reflection"]["active"]
assert len(film["puddles"])==len(full["puddles"])==4 and all(not x["visible"] for x in film["puddles"]) and all(x["visible"] for x in full["puddles"])
assert all(abs(a["wetness"]-b["wetness"])<1e-6 for a,b in zip(film["puddles"],full["puddles"]))
assert p["focused_foreground"]["selection_sha256"]=="80c577deb39ca48517e6ee19f41807c442780b4824119319134fb5628d552ba6"
assert len(p["focused_foreground"]["sites"])==3
assert [b["owner"]["count"] for b in p["focused_foreground"]["batches"]]==[2,1]
a={n:np.array(Image.open(out/(n+".png")).convert("RGB"),dtype=np.int16) for n in names}
assert all(im.shape==(700,1280,3) for im in a.values())
ids=a["focused-owner-mask"];exclude=np.zeros(ids.shape[:2],bool); colors={}
for e in p["focused_palette"]:
    x,y=map(round,e["pixel"]); assert 25<x<1255 and 25<y<675
    colors[e["category"]]=np.median(ids[y-2:y+3,x-2:x+3],axis=(0,1)).astype(np.int16)
    exclude[y-24:y+25,x-24:x+25]=True
assert len(colors)==16
for k,c in colors.items():
    for kk,cc in colors.items():
        if k!=kk:assert np.max(np.abs(c-cc))>35,(k,kk,c,cc)
changed=np.max(np.abs(ids-a["focused-film-plus-pools"]),axis=2)>30
masks={k:(np.max(np.abs(ids-c),axis=2)<=8)&changed&~exclude for k,c in colors.items()}
# Some pools are occluded / offscreen. Proof is native discard/depth marker pixels,
# separate projected support receipt; don't manufacture coverage for missing owners.
pool_union=np.zeros(ids.shape[:2],bool)
for e in p["focused_pool_projection"]:
    k=e["id"]; m=masks[k]; pool_union |= m
    assert abs(e["world_y"]-.052)<1e-4
    if not any(c["behind"] for c in e["corners"]):
        qn=np.array([c["normalized"] for c in e["corners"]])*[1280,700]
        ys,xs=np.nonzero(m)
        assert not len(xs) or (xs.min()>=qn[:,0].min()-2 and xs.max()<=qn[:,0].max()+2 and ys.min()>=qn[:,1].min()-2 and ys.max()<=qn[:,1].max()+2),(k,"mask outside projected plane")
assert sum(int(masks[k].sum()) for k in ("foreground_c2","foreground_c3"))>=100
assert sum(int(masks[k].sum()) for k in ("a57_base","a57_near","a57_mid"))>=100
assert int(masks["paver"].sum())>=100
luma=np.array([.2126,.7152,.0722]); measures={}
lower=np.indices(ids.shape[:2])[0]>=350
for tag,im in (("historical_film",a[names[1]]),("historical_full",a[names[2]]),("pool_increment",a[names[2]]),("restored",a[names[-1]])):
    b=a[names[1]] if tag=="pool_increment" else a[names[0]]
    delta=np.max(np.abs(im-b),axis=2); gray=(im.max(axis=2)-im.min(axis=2)<=18)&(im@luma>=65)
    def stats(mask):
        n=int(mask.sum())
        return {"support_pixels":n,"changed_gt8_pixels":int(((delta>8)&mask).sum()),"gray_changed_pixels":int(((delta>8)&gray&mask).sum()),"delta_luma_median":float(np.median((im@luma-b@luma)[mask])) if n else None,"rgb_median":np.median(im[mask],axis=0).tolist() if n else None}
    measures[tag]={"lower_frame":stats(lower&~exclude),"outside_pool_support":stats(lower&~pool_union&~exclude),"inside_pool_support":stats(pool_union),"owners":{k:stats(m) for k,m in masks.items()}}
result={"actual_native_focused_diagnostic":True,"visual_acceptance":False,"production_change":False,"prior_actual_R3_reviewed":True,"owner_masks":{k:int(m.sum()) for k,m in masks.items()},"pool_projection":p["focused_pool_projection"],"measures":measures,"raw_png_sha256":{n:hashlib.sha256((out/(n+".png")).read_bytes()).hexdigest() for n in names},"note":"Gray and delta metrics diagnose causality, not visual acceptance; check actual PNG. Zero marker pixels are explicitly absent/occluded, not proof no surface."}
(out/"focused-causal-score.json").write_text(json.dumps(result,indent=2)+"\n")
print("A151_WET_SCENE_FOCUSED_CAUSAL_GATE_PASS",result["owner_masks"])
