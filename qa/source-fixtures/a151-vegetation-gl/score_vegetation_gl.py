"""Read-only grading of actual native full-frame captures; no visual acceptance."""
import argparse,json,hashlib
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import binary_erosion
P=argparse.ArgumentParser();P.add_argument("root",type=Path);P.add_argument("--report",default="vegetation-gl-world.json");P.add_argument("--out",default="vegetation-gl-score.json");args=P.parse_args()
j=json.loads((args.root/args.report).read_text())
assert j["normal_new"] and j["exact_protected_state_restored"] and j["save_continue_not_retested"] and j["no_rain_replay"]
assert set(j["vegetation_stages"])=={"clear","overcast"}
out={"diagnostic_only":True,"backend":j["actual_backend"],"stages":{},"owner_support_limitations":"Eroded marker pixels within actual owner AABB guard; thin leaves may lack support; not whole canopy nor source-pixel correspondence."}
def get(name):
 x=np.asarray(Image.open(args.root/(name+".png")).convert("RGB"),dtype=float)
 assert x.shape==(700,1280,3)
 return x
def luma(x):return x@np.array([.2126,.7152,.0722])
def summaries(x,m):
 p=x[m]
 if len(p)<50:return {"supported_pixels":len(p),"status":"insufficient precise interior owner support"}
 lv=luma(p);mx=p.max(1);mn=p.min(1)
 return {"supported_pixels":len(p),"luma_p10_p50_p90_p99":np.percentile(lv,[10,50,90,99]).tolist(),"median_RGB":np.median(p,axis=0).tolist(),"green_over_red_median":float(np.median((p[:,1]+1)/(p[:,0]+1))),"bright_neutral_count":int(((lv>=130)&((mx-mn)<=.15*np.maximum(mx,1))).sum()),"bright_neutral_denominator":len(p)}
for stage,d in j["vegetation_stages"].items():
 assert d["restored_exact_resource_and_physical_state"]
 row={r["id"]:r for r in d["rows"]}
 for name,r in row.items():
  if "png_sha256" in r:assert hashlib.sha256((args.root/(name+".png")).read_bytes()).hexdigest()==r["png_sha256"]
 orig=get(stage+"-original");a2=get(stage+"-original-a2");rest=get(stage+"-restored");mask=get(stage+"-owner")
 sites=d["palette_sites"];k=[p["category"] for p in sites]
 centroids=[]
 guard=d["owner_projection_guard"]
 palette_exclude=np.zeros(mask.shape[:2],bool)
 for p in sites:
  x,y=p["pixel"];cal=mask[y-2:y+3,x-2:x+3];med=np.median(cal.reshape(-1,3),axis=0)
  assert np.max(np.linalg.norm(cal-med,axis=2))<=5,"palette interior heterogeneous"
  centroids.append(med);palette_exclude[max(y-24,0):y+25,max(x-24,0):x+25]=True
 centroids=np.asarray(centroids)
 dis=np.linalg.norm(mask[:,:,None,:]-centroids[None,None,:,:],axis=3)
 sorted_dis=np.sort(dis,axis=2);cls=np.argmin(dis,axis=2)
 assert np.min(np.linalg.norm(centroids[:,None,:]-centroids[None,:,:]+np.eye(len(k))[:,:,None]*1000,axis=2))>15
 stage_out={"calibrated_palette":dict(zip(k,centroids.tolist())),"owners":{}}
 modes=["source-unlit","source-f0","spec-off","backlight-off"] if stage=="clear" else []
 variants={mode:get(stage+"-"+mode) for mode in modes}
 for ii,c in enumerate(k):
  bound=np.zeros(mask.shape[:2],bool)
  for x1,y1,x2,y2 in guard.get(c,[]):bound[y1:y2,x1:x2]=True
  raw=(cls==ii)&(dis[:,:,ii]<=5)&((sorted_dis[:,:,1]-sorted_dis[:,:,0])>9)&bound&~palette_exclude
  coincid=np.linalg.norm(orig-centroids[ii],axis=2)<=5
  eroded=binary_erosion(raw&~coincid,iterations=1)
  stable=eroded&(np.abs(orig-a2).max(2)<=3)&(np.abs(orig-rest).max(2)<=3)
  o={"raw_marker_support":int(raw.sum()),"coincident_baseline_excluded":int((raw&coincid).sum()),"eroded_support":int(eroded.sum()),"stable_AA2_restore_support":int(stable.sum()),"original":summaries(orig,stable),"a2":summaries(a2,stable),"restored":summaries(rest,stable)}
  if stable.sum()>=50:
   o["baseline_repeat_max_rgb_p95"]=float(np.percentile(np.abs(orig-a2).max(2)[stable],95))
   o["restore_max_rgb_p95"]=float(np.percentile(np.abs(orig-rest).max(2)[stable],95))
   for mode,im in variants.items():
    o[mode]=summaries(im,stable)
    diff=(im-orig)
    o[mode]["luma_delta_p10_p50_p90"]=np.percentile(luma(diff)[stable],[10,50,90]).tolist()
    o[mode]["delta_gt8_rgb_count"]=int((np.abs(diff).max(2)[stable]>8).sum())
  stage_out["owners"][c]=o
 if stage in ["clear","overcast"]:
  chart=get(stage+"-neutral-chart");chart_rows=[]
  for q in d["chart_sites"]:
   x,y=q["pixel"];patch=chart[y-4:y+5,x-4:x+5]
   chart_rows.append({"row":q["row"],"linear":q["linear"],"median_RGB":np.median(patch.reshape(-1,3),axis=0).tolist()})
  stage_out["neutral_chart"]=chart_rows
 out["stages"][stage]=stage_out
for c in ("cal2","cal3","island6_leaf","island6_branch","island6_trunk","island_near_leaf","island_mid_leaf","island_far_6","island_far_other"):
 support={s:d["owners"].get(c,{}).get("stable_AA2_restore_support",0) for s,d in out["stages"].items()}
 out.setdefault("coverage",{})[c]={"actual_stable_interior_pixels":support,"all_comparable":min(support.values())>=50}
out["hold_visual_acceptance"]=True
out["moon_down_not_retested"]=True
out["physical_android_not_tested"]=True
(args.root/args.out).write_text(json.dumps(out,indent=2))
print(json.dumps(out["coverage"],indent=2))
