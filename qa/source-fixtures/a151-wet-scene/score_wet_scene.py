"""Fail closed on actual owner visibility, calibrated marker colors, camera and restores.
Not a photorealism score: only the real matched diagnostic images can support review."""
import json, pathlib, sys, hashlib
import numpy as np
from PIL import Image
out=pathlib.Path(sys.argv[1]); proof=json.loads((out/"a151-proof.json").read_text())
assert proof["actual_native"] and proof["mode"]=="grass+r5"
assert len(proof["views"])==12
d=proof["wet_scene_diagnostic"]; assert all(d[k] for k in ["qa_only","actual_source_frame","weather_unchanged","all_target_materials_exact_restored","geometry_equal","grass_exact","sky_exact","facade_exact"])
assert proof["wet_historical_moisture_replay"]["initial_exact_restored"]
replay=proof["wet_historical_moisture_replay"]
assert replay["fine"]["step_count"]==43200 and replay["coarse"]["step_count"]==720
assert abs(replay["fine"]["rain_mm_exact_integral"]-10.3)<1e-6
assert abs(replay["fine"]["dry_initial_final"]["saturation"]-1)<1e-6
assert replay["source_before"]==replay["source_restored"]
names=["wet-combined-B","wet-historical-home-replay","wet-same-weather-dry-surfaces","wet-restored-surfaces","wet-owner-id","wet-unlit-source","wet-neutral-chart","wet-final-restored"]
imgs={n:np.asarray(Image.open(out/(n+".png")).convert("RGB"),dtype=np.int16) for n in names}
assert all(a.shape==(700,1280,3) for a in imgs.values())
r=[v for v in proof["views"] if v["id"]=="wet-combined-B"]; assert len(r)==1
base=r[0]; actual=proof["wet_scene_diagnostic_views"]
assert {v["id"] for v in actual}==set(names[1:])
for v in actual:
    assert v["camera"]==base["camera"] and v["clock"]==base["clock"] and v["weather"]==base["weather"] and v["fixtures"]==45 and v["photo_enabled"] and v["size"]==[1280,700]
    assert v["terrain_active"] and not v["source_tile_visible"] and abs(v["canonical_wetness"]-v["terrain_wetness"])<1e-6
    expected=0 if v["id"]=="wet-same-weather-dry-surfaces" else base["canonical_wetness"]
    assert abs(v["canonical_wetness"]-expected)<1e-6
palette=proof["wet_marker_palette_sites"]; assert len(palette)==7
image=imgs["wet-owner-id"]; exclude=np.zeros(image.shape[:2],bool)
colors={}
for e in palette:
    x,y=map(round,e["pixel"]);assert 25<x<1255 and 25<y<675
    colors[e["category"]]=np.median(image[y-2:y+3,x-2:x+3],axis=(0,1)).astype(np.int16)
    exclude[max(0,y-24):min(700,y+25),max(0,x-24):min(1280,x+25)]=True
assert set(colors)=={"lawn","terrain","paver","near_leaf","near_wood","far_tree","calathea"}
for k,c in colors.items():
    assert c.max()-c.min()>80,(k,c)
    for kk,cc in colors.items():
        if k!=kk:assert np.max(np.abs(c-cc))>35,(k,kk,c,cc)
# Exact palette and source changed-pixel condition. No guessed semantic ROI if marker absent.
changed=np.max(np.abs(image-imgs["wet-restored-surfaces"]),axis=2)>30
luma=np.array([.2126,.7152,.0722]);scores={}
for k,c in colors.items():
    mask=(np.max(np.abs(image-c),axis=2)<=8)&changed&~exclude
    count=int(mask.sum());assert count>=100,(k,count,"owner not visibly proven")
    stat={}
    for n in ("wet-combined-B","wet-historical-home-replay","wet-same-weather-dry-surfaces","wet-restored-surfaces","wet-unlit-source","wet-final-restored"):
        values=imgs[n][mask];lum=values@luma
        stat[n]={"rgb_median":np.median(values,axis=0).tolist(),"luma_percentiles":np.percentile(lum,[10,50,90,99]).tolist()}
    scores[k]={"owner_pixels":count,"marker_rgb":c.tolist(),"stats":stat}
chart=[]
for e in proof["wet_chart_sites"]:
    x,y=map(round,e["pixel"]);assert 5<x<1275 and 5<y<695
    rgb=np.median(imgs["wet-neutral-chart"][y-2:y+3,x-2:x+3],axis=(0,1))
    chart.append({"row":e["row"],"linear":e["linear"],"rgb":rgb.tolist(),"luma":float(rgb@luma)})
assert len(chart)==6
for row in (0,1):
    seq=[c["luma"] for c in chart if c["row"]==row]
    assert len(seq)==3 and seq[0]+8<seq[1] and seq[1]+8<seq[2],(row,seq)
    # Calibrated row zero is unlit; actual renderer response measured, not assumed.
outdata={"actual_native_scoped_qa":True,"visual_acceptance":False,"no_default_or_android_claim":True,"weather_clock_unchanged":True,"exact_material_restoration":True,"visible_owner_masks_pass":True,"owner_scores":scores,"actual_chart":chart,"raw_png_sha256":{n:hashlib.sha256((out/(n+".png")).read_bytes()).hexdigest() for n in names},"note":"Owner stats are diagnostic, not reflectance calibration against uncalibrated external photos. Far A122 unlit = baked source output, not physical albedo."}
(out/"wet-scene-independent-score.json").write_text(json.dumps(outdata,indent=2)+"\n")
print("A151_WET_SCENE_OWNER_CALIBRATION_PASS", {k:v["owner_pixels"] for k,v in scores.items()})
