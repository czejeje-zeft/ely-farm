"""Matched water owner ROI metrics; wave TIME not frozen, no acceptance."""
import hashlib,json,pathlib,sys
import numpy as np
from PIL import Image
p=pathlib.Path(sys.argv[1]);r=json.loads((p/"proof.json").read_text());source=json.loads((p/"water-source-receipt.json").read_text());w=json.loads((p/"watchdog.json").read_text())
assert r["actual_world"] and r["qa_only"] and r["camera_pose_fixed"] and r["game_clock_fixed"] and r["shader_TIME_not_frozen"]
for key in ("source_geometry_and_colliders_preserved","fish_regions_and_gates_preserved","same_canonical_ledger_and_inventory","a55_facade_and_45_lamps_preserved","source_materials_restored","no_new_probe","no_new_planar","sky_only_not_scene_reflection"):assert r[key],key
assert not r["visual_acceptance"] and source["source_owner_count"]==8 and len(source["source_bank_bounds"])==8
assert source["source_bank_bounds"][5]["plan_bounds"][2]==20 and source["source_bank_bounds"][5]["collision_shapes"]==0
assert all(x["collision_shapes"]==1 for i,x in enumerate(source["source_bank_bounds"]) if i!=5)
assert all(x["all_source_uniforms_preserved"] for x in source["rows"])
assert source["target_owner_id"]==5 and source["only_river_candidate"] and source["non_target_source_materials"]==7
assert [x["id"] for x in source["rows"] if x["candidate_installed"]]==[5]
assert [x["id"] for x in source["rows"] if x["non_target_untouched"]]==[0,1,2,3,4,6,7]
assert all(x["candidate_sha256"]=="" for x in source["rows"] if x["id"]!=5)
assert r["only_river_candidate"] and r["non_target_materials_exact"]==7
expected_integrity=["bind-complete","shot-before original","shot-after original","shot-before owner-magenta","shot-after owner-magenta","before-switch true","after-switch true","shot-before candidate","shot-after candidate","before-switch false","after-switch false","shot-before restored","shot-after restored","final-restored"]
assert r["source_integrity_checkpoints"]==expected_integrity, r["source_integrity_checkpoints"]
assert w["exit_code"]==0 and w["watchdog"] is None and w["actual_marker"] and w["proof_exists"]
tags=["original","owner-magenta","candidate","restored"];assert [x["tag"] for x in r["shots"]]==tags
assert len({x["camera"] for x in r["shots"]})==1 and len({x["game_ms"] for x in r["shots"]})==1
def im(n):
 f=p/(n+".png");q=Image.open(f).convert("RGB");assert q.size==(1280,720)
 return np.asarray(q,dtype=np.int16)
a,b,c,d=map(im,tags)
mask=(b[:,:,0]>90)&(b[:,:,2]>90)&(b[:,:,1]<np.minimum(b[:,:,0],b[:,:,2])*.45)&(np.abs(a-b).max(axis=2)>30)
assert mask.sum()>200,"target water surface owner mask missing"
Image.fromarray(np.uint8(mask)*255).save(p/"owner-mask.png")
res={"scope":"actual matched camera/time water-owner ROI; animated shader TIME is not frozen, no visual acceptance","owner_pixels":int(mask.sum()),"source_target":r["site"],"scenario":r["scenario"],"rows":{},"image_sha256":{}}
for tag,img in zip(tags,(a,b,c,d)):
 rgb=img[mask];luma=rgb@np.array([.2126,.7152,.0722])
 res["rows"][tag]={"median_rgb":np.median(rgb,axis=0).tolist(),"median_luma":float(np.median(luma)),"mean_abs_change_from_original":float(np.abs(img-a)[mask].mean())}
 res["image_sha256"][tag]=hashlib.sha256((p/(tag+".png")).read_bytes()).hexdigest()
(p/"actual-water-roi-diagnostic.json").write_text(json.dumps(res,indent=2)+"\n")
print("A145_ACTUAL_WATER_OWNER_ROI_DIAGNOSTIC",int(mask.sum()),"visual review pending")
