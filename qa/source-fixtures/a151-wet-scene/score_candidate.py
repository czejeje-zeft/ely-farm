"""Actual native paired appearance evaluation; fail closed on source/dry/reference gates.
Numerical wet acceptance remains provisional until actual full-frame visual review."""
import json,pathlib,sys,hashlib
import numpy as np
from PIL import Image
out=pathlib.Path(sys.argv[1]); prior=pathlib.Path(sys.argv[2])
p=json.loads((out/"a151-proof.json").read_text()); q=json.loads((prior/"a151-proof.json").read_text())
assert p["candidate_qa_only"] and p["candidate_exact_restored"] and p["actual_native"] and p["mode"]=="grass+r5"
for k in ("normal_menu_new_save_continue","canonical_goods_state_equal","forced_postapply_exact_rollback","visual_geometry_and_weather_parity","native_clock_staged_visual_only"):assert p[k]
assert p["live_clock_later"]["elapsed_game_ms"]>p["live_clock_started"]["elapsed_game_ms"]
assert p["actual_wet_weather"]==q["actual_wet_weather"]
assert p["candidate_history"]==q["focused_history"]
for k in ("new","continue"):
    g=p[k];t=p[k+"_terrain"]
    assert g["requested"] and g["applied"] and g["mode"]=="grass+r5" and g["r5_terrain"]
    assert g["setup"]["near_owners"]==4 and g["setup"]["source_site_count"]==1677
    assert t["requested"] and t["applied"] and t["ok"] and t["source_geometry_and_collision_unchanged"]
    assert t["canonical_collision_count"]==1003
    assert t["exact_r5_dry_binding"]==q[k+"_terrain"]["exact_r5_dry_binding"]
    m=t["native_grid"]["metrics"];assert t["native_grid"]["regions"]==4 and t["native_grid"]["texture_count"]==3 and t["native_grid"]["collision_disabled"]
    assert m["true_positive"]==4237 and m["outer_full_cells"]==3694 and not m["protected_core_visible_vertices"] and not m["outer_cells_missing_corners"]
assert p["actual_a57_roots"]["hits"]>=12 and p["actual_a57_roots"]["max_height_error_m"]<=.0005
views={x["id"]:x for x in p["views"]};assert len(views)==16 and len(p["views"])==16
names= [f"day-{d}-{kind}" for d in ("2m","6m") for kind in ("original","candidate","restored")]+[f"rain-{d}-{kind}" for d in ("6m","2m") for kind in ("local-dry","original","candidate","owner","restored")]
assert set(views)==set(names)
for v in views.values():
    assert v["fixtures"]==45 and v["photo_enabled"] and v["size"]==[1280,700] and v["msaa"]==0 and v["scale"]==1
    assert v["terrain_active"] and not v["source_tile_visible"] and abs(v["canonical_wetness"]-v["terrain_wetness"])<1e-6
a={n:np.array(Image.open(out/(n+".png")).convert("RGB"),dtype=np.int16) for n in names}
assert all(im.shape==(700,1280,3) for im in a.values())
luma=np.array([.2126,.7152,.0722]);results={}
def erode(m,n=2):
    v=m.copy()
    for _ in range(n):
        w=np.zeros_like(v)
        w[1:-1,1:-1]=v[1:-1,1:-1]&v[:-2,1:-1]&v[2:,1:-1]&v[1:-1,:-2]&v[1:-1,2:]
        v=w
    return v
def gray_change(cur,baseline):
    return (np.max(np.abs(cur-baseline),axis=2)>8)&(cur.max(axis=2)-cur.min(axis=2)<=18)&(cur@luma>=65)
def mark_masks(d):
    img=a[f"rain-{d}-owner"];color={};exclude=np.zeros(img.shape[:2],bool)
    for e in p["candidate_rain"][d]["palette"]:
        x,y=map(round,e["pixel"]);assert 25<x<1255 and 25<y<675
        color[e["category"]]=np.median(img[y-2:y+3,x-2:x+3],axis=(0,1)).astype(np.int16)
        exclude[y-24:y+25,x-24:x+25]=True
    assert len(color)==16
    for k,c in color.items():
        for kk,cc in color.items():
            if k!=kk:assert np.max(np.abs(c-cc))>35
    changed=np.max(np.abs(img-a[f"rain-{d}-original"]),axis=2)>30
    return {k:(np.max(np.abs(img-c),axis=2)<=8)&changed&~exclude for k,c in color.items()}
def seam(ms,old,new,base):
    # Actual adjoining A57 raster owner boundary, no projected rectangle guess.
    result={}
    for x,y in (("a57_base","a57_mid"),("a57_mid","a57_near")):
        v=[]
        for axis in (0,1):
            for i in (1,2,3):
                for left,right in ((ms[x],ms[y]),(ms[y],ms[x])):
                    if axis==0:
                        f=left[:-i,:]&right[i:,:]
                        def calc(z):return (z[:-i,:]@luma-z[i:,:]@luma)[f]
                    else:
                        f=left[:,:-i]&right[:,i:]
                        def calc(z):return (z[:,:-i]@luma-z[:,i:]@luma)[f]
                    if not f.any():continue
                    ref=calc(base);v.append((np.abs(calc(old)-ref),np.abs(calc(new)-ref)))
        if v:
            o=np.concatenate([k[0] for k in v]);n=np.concatenate([k[1] for k in v])
            result[x+"|"+y]={"pairs":int(len(o)),"original_excess_luma_median":float(np.median(o)),"candidate_excess_luma_median":float(np.median(n)),"original_excess_luma_p95":float(np.percentile(o,95)),"candidate_excess_luma_p95":float(np.percentile(n,95))}
        else:result[x+"|"+y]={"pairs":0}
    return result
for d in ("2m","6m"):
    r=p["candidate_rain"][d];day=p["candidate_day"][d]
    assert day["original"]==day["restored"] and r["initial"]==r["restored"]
    for k in ("root_before","root_after"):
        assert r[k]["hits"]>=12 and r[k]["max_height_error_m"]<=.0005
    for k in ("wet_timer","dry_timer"):
        assert r[k]["process_timer_wraps"]>0
        f=r[k]["frames"][-1];assert abs(f["base"]-r[k]["expected"])<1e-6 and abs(f["near"]-r[k]["expected"])<1e-6 and abs(f["mid"]-r[k]["expected"])<1e-6
    assert r["reflection"]["after"]>r["reflection"]["before"] and r["reflection"]["interval"]==.25
    for kind,pair in (("day",day["candidate"]),("rain",r["candidate"])):
        for g in pair["ground"]:
            assert g["prior"]["code_sha256"]=="320311a4a2270863a47a30eca970697493243045910d6da639c27d3c80f931f7"
            assert g["candidate"]["code_sha256"]=="2ad8086c7540f1a5096a82a40e7874ed4b4be7ad988418ed9f954b6fceefe37f"
            assert g["prior"]["params"]==g["candidate"]["params"]
        for k in pair["stone_before"]:
            if k not in ("roughness","metallic_specular"):assert pair["stone_before"][k]==pair["stone_candidate"][k]
        if kind=="day":assert pair["stone_before"]==pair["stone_candidate"]
    for dayrain,kinds in (("day",("original","candidate","restored")),("rain",("local-dry","original","candidate","owner","restored"))):
        v=views[f"{dayrain}-{d}-{kinds[0]}"]
        for k in kinds:
            u=views[f"{dayrain}-{d}-{k}"];assert u["camera"]==v["camera"] and u["clock"]==v["clock"] and u["weather"]==v["weather"]
    assert views[f"day-{d}-original"]["camera"]==views[f"rain-{d}-original"]["camera"]
    masks=mark_masks(d);st=a[f"day-{d}-original"];sr=a[f"day-{d}-restored"];sc=a[f"day-{d}-candidate"]
    # Stable source raster core of exact ground/pavers excludes temporal
    # blades and boundary antialiasing. Require exact identity within this
    # conservative witness; no whole-frame claim for moving foliage/time.
    static=erode((masks["a57_base"]|masks["a57_near"]|masks["a57_mid"]|masks["paver"])&np.all(st==sr,axis=2),3)
    assert static.sum()>=500
    dry_exact=int((np.all(st==sc,axis=2)&static).sum()); dry_n=int(static.sum())
    old=a[f"rain-{d}-original"];new=a[f"rain-{d}-candidate"];base=a[f"rain-{d}-local-dry"];restore=a[f"rain-{d}-restored"]
    oldgray=gray_change(old,base);newgray=gray_change(new,base);restoregray=gray_change(restore,base)
    stats={}
    for k,m in masks.items():
        n=int(m.sum())
        if n==0:stats[k]={"support_pixels":0};continue
        og=int((oldgray&m).sum());ng=int((newgray&m).sum());rg=int((restoregray&m).sum())
        wet_delta=(new@luma-base@luma)[m]
        stats[k]={"support_pixels":n,"old_gray_changed":og,"candidate_gray_changed":ng,"restore_gray_noise":rg,"gray_reduction_after_restore_noise":1-max(0,ng-rg)/max(1,og-rg),"old_luma_delta_median":float(np.median((old@luma-base@luma)[m])),"candidate_luma_delta_median":float(np.median(wet_delta)),"candidate_local_positive_gt3":int((wet_delta>3).sum()),"candidate_darkening_lt_minus3":int((wet_delta< -3).sum()),"candidate_wet_detail_luma_p10_p90":np.percentile((new@luma)[m],[10,90]).tolist()}
    results[d]={"dry_protected_pixels":dry_n,"dry_exact_pixels":dry_exact,"dry_exact_fraction":dry_exact/dry_n,"owners":stats,"seams":seam(masks,old,new,base)}
gates={"dry_source_raster_exact":all(x["dry_exact_pixels"]==x["dry_protected_pixels"] for x in results.values()),"gray_reduction_6m":all(results["6m"]["owners"][k]["gray_reduction_after_restore_noise"]>=.90 for k in ("a57_base","paver")),"wet_not_dry_reversion":all(results["6m"]["owners"][k]["candidate_darkening_lt_minus3"]>.10*results["6m"]["owners"][k]["support_pixels"] for k in ("a57_base","paver"))}
result={"actual_native_candidate":True,"qa_only":True,"visual_acceptance":False,"gates":gates,"results":results,"raw_png_sha256":{n:hashlib.sha256((out/(n+".png")).read_bytes()).hexdigest() for n in names},"note":"Actual visual review of full frames mandatory, especially localized sheen, paver microstructure and owner handoff. Local relief approximation, not hydrology or Android."}
(out/"wet-appearance-candidate-score.json").write_text(json.dumps(result,indent=2)+"\n")
print("A151_WET_APPEARANCE_CANDIDATE_METRICS",gates)
assert all(gates.values()),gates
