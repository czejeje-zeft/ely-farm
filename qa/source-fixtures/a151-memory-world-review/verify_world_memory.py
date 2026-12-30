"""Review-only actual native memory proof. GPU digest equivalence is exact; dynamic world pixel parity uses recorded matched temporal controls."""
import argparse, hashlib, io, json, pathlib, zipfile
import numpy as np
from PIL import Image, ImageDraw
P=pathlib.Path
a=argparse.ArgumentParser();a.add_argument("--out",type=P,required=True);a.add_argument("--reference",type=P,required=True);x=a.parse_args()
out=x.out;pre=out/"memory-before"
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
assert sha(x.reference)=="21eacca55628b01e8663c1eb64601ddae83154e4efefe8f647fbbde6dc9436e6"
proof=json.loads((out/"a151-proof.json").read_text())
mem=json.loads((out/"a151-world-memory-proof.json").read_text())
assert mem["ok"] and mem["no_compression_or_resolution_change"]
assert proof["actual_native"] and proof["normal_menu_new_save_continue"] and proof["canonical_goods_state_equal"]
assert proof["forced_postapply_exact_rollback"] and proof["visual_geometry_and_weather_parity"]
assert not json.loads((out/"a151-independent-score.json").read_text())["hold_gray_or_regression"]
for phase in ("new","continue"):
 r=mem[phase];w=mem[phase+"_world"]
 assert r["ok"] and r["fixed_state_exact"] and r["live_weak_refs"]==0
 assert r["after_fixed_bank"]==r["before_fixed_bank"]
 assert r["authoring_count_before"]==3 and r["authoring_count_after"]==0
 assert r["rgba8_resolution_unchanged"] and not r["compression"] and not r["new_material_bank"] and r["no_update_texture_list_called"]
 assert len(r["source_2d_rids"])==6 and r["calibration"]["ok"] and r["calibration"]["actual_gpu_texels"]==87381 and r["calibration"]["calibration_errors"]==0
 assert r["released_texture_bytes_immediate"]>=125829120 and r["released_texture_bytes_final"]>=125829120
 assert w["actual_video_drop_bytes"]>=125829120 and w["actual_immediate_video_drop_bytes"]>=125829120
 assert w["source_owner_equal"] and w["collision_count"]==1003 and w["fixtures"]==45 and w["wall_material_exact"]
 assert w["canonical_wetness"]==w["terrain_wetness"]
 assert w["canonical_director_goods_valid_exact"]
 assert w["live_clock_progress"] if phase=="new" else w["canonical_qa_boundary_clock_unchanged"]
 assert len(r["before_gpu_and_source_mips"])==6 and len(r["after_gpu_mips"])==6
 for b,c in zip(r["before_gpu_and_source_mips"],r["after_gpu_mips"]):
  assert (b["id"],b["kind"])==(c["id"],c["kind"]) and b["gpu"]==c["gpu"]
  assert b["gpu"]["ok"] and b["gpu"]["bad_or_mismatched_texels"]==0
  assert len(b["source_mips"])==len(b["gpu"]["mips"])==12
  assert b["image_bytes"]==22369620 and b["gpu"]["actual_gpu_texels"]==5592405
 assert sum(q["gpu"]["actual_gpu_texels"] for q in r["after_gpu_mips"])==33554430
assert mem["new_live_after_release"]["running"] and mem["new_live_after_release"]["after"]["elapsed_game_ms"]>mem["new_live_after_release"]["before"]["elapsed_game_ms"]
live=mem["continue_canonical_live_snapshot"]
assert live["canonical_live_director_exact"] and live["saved_goods_exact"] and live["clock_ms"]==live["director_clock_ms"]
for phase in ("before_release","after_release_visual"):
 staged=mem[phase+"_intentionally_unsaveable"]
 assert staged["ok"] and staged["state_empty_by_clock_mismatch"] and staged["direct_director_exact"] and staged["goods_exact"] and staged["simulation_not_running"] and staged["no_save_or_director_restore"]
 assert staged["staged_clock_ms"]!=staged["canonical_director_clock_ms"]==live["clock_ms"]
 restored=mem[phase+"_canonical_restored"]
 assert restored["ok"] and restored["clock_exact"] and restored["full_state_exact"] and restored["canonical_weather_leaf_wetness_exact"] and restored["camera_exact"] and restored["simulation_not_running"] and restored["no_staged_save_or_resume"]
 assert restored["clock_ms"]==restored["director_clock_ms"]==live["clock_ms"]
 for k in ("full_state_sha256","director_sha256","goods_sha256"):assert restored[k]==live[k]
assert mem["continue_world"]["clock_before"]==mem["continue_world"]["clock_after"]==mem["continue_live_before_visual"]["clock"]
assert mem["continue_fresh_offline_bank"]["three_sources"] and mem["continue_fresh_offline_bank"]["fresh_terrain_node"] and mem["continue_fresh_offline_bank"]["fresh_asset_resource"] and mem["continue_fresh_offline_bank"]["fresh_array_rids"]
assert mem["offline_rehydration_exact"]["source_and_gpu_mips"] and mem["offline_rehydration_exact"]["regions_and_scalar_state"]
assert mem["new"]["before_gpu_and_source_mips"]==mem["continue"]["before_gpu_and_source_mips"]
assert mem["offline_rehydration_exact"]["offline_binding_sha256"]=="de1d98fbe136dccf7af4377286ac41bf36a6a7e5253ff6126692e0d24c3b593d"
f=mem["final_after_source_rollback_and_resume"]
assert f["same_bank_exact"] and f["authoring_count"]==0 and f["active"] and not f["source_visible"] and f["original_forced_rollback"] and f["original_visual_owner_gate"]
assert f["canonical_wetness"]==f["terrain_wetness"] and mem["pre_release_actual_wet_weather"]==mem["post_release_actual_wet_weather"]
polys={2:[(772.926,275.187),(823.8,486.342),(492.2,486.344),(543.072,275.188)],6:[(699.702,350.309),(707.822,373.333),(608.178,373.333),(616.298,350.309)]}
def im(data):
 i=Image.open(data).convert("RGB");assert i.size==(1280,700)
 return np.array(i,dtype=np.int16)
def compare(a,b,mask):
 d=np.abs(a[mask]-b[mask]);return {"mean_abs":float(d.mean()),"gt4_fraction":float(np.any(d>4,axis=1).mean()),"max_abs":int(d.max())}
def stat(im,mask):
 v=im[mask];return {"median_luma":float(np.median(v@np.array([.2126,.7152,.0722]))),"gray96_count":int(np.all(v==96,axis=1).sum())}
before={r["id"]:r for r in mem["pre_release_views"]};after={r["id"]:r for r in mem["post_release_views"]}
result={"review_only":True,"actual_world":True,"physical_android":False,"automatic_visual_acceptance":False,"manual_visual_review_required":True,"new_and_continue":{},"matched_dynamic_world":{}}
for p in ("new","continue"):result["new_and_continue"][p]={"texture_drop_bytes":mem[p]["released_texture_bytes_final"],"video_drop_bytes":mem[p+"_world"]["actual_video_drop_bytes"],"actual_gpu_texels_exact":33554430}
with zipfile.ZipFile(x.reference) as z:
 for site,dist in [('dry-near',2),('dry-medium',6),('wet-medium',6)]:
  tags=[f'grass-{dist}m-candidate-B',f'grass-{dist}m-candidate-B2'] if site.startswith("dry") else ["wet-combined-B","wet-combined-B2"]
  ref_tag=tags[0]
  for tag in tags:
   ba,bb=before[tag],after[tag]
   for k in ["size","camera","msaa","scale","fixtures","photo_enabled","clock","weather","live_leaf_params","canonical_wetness","terrain_wetness","grass_mode","terrain_active","source_tile_visible"]:
    assert ba[k]==bb[k],(site,tag,k)
   assert ba["terrain_active"] and ba["grass_mode"]==2 and ba["fixtures"]==45 and ba["photo_enabled"] and not ba["source_tile_visible"]
  ims_a=[im(pre/(t+".png")) for t in tags];ims_b=[im(out/(t+".png")) for t in tags]
  reference_file=f"a151-runtime-review/grass-r5/{ref_tag}.png";old=im(io.BytesIO(z.read(reference_file)))
  roi=Image.new("1",(1280,700));ImageDraw.Draw(roi).polygon(polys[dist],fill=1)
  masks={"frame":np.ones((700,1280),dtype=bool),"locked_grass_roi":np.array(roi,dtype=bool)}
  record={"input_sha256":{"before":{t:sha(pre/(t+".png")) for t in tags},"after":{t:sha(out/(t+".png")) for t in tags},"accepted_r4_before":hashlib.sha256(z.read(reference_file)).hexdigest()},"metrics":{}}
  for name,mask in masks.items():
   aa=compare(*ims_a,mask);bb=compare(*ims_b,mask)
   ab=[compare(i,j,mask) for i in ims_a for j in ims_b]
   baseline=compare(old,ims_a[0],mask)
   postref=compare(old,ims_b[0],mask)
   sta=[stat(i,mask) for i in ims_a];stb=[stat(i,mask) for i in ims_b]
   med_a=float(np.median([v["median_luma"] for v in sta]));med_b=float(np.median([v["median_luma"] for v in stb]))
   temporal_med=max(abs(sta[0]["median_luma"]-sta[1]["median_luma"]),abs(stb[0]["median_luma"]-stb[1]["median_luma"]))
   # World foliage and rain continue shader TIME, so exact GPU content proof
   # is supplemented by A/A and B/B measured temporal controls. A single
   # 8-bit quantization unit and one percent raster coverage are the
   # explicitly bounded diagnostic allowance, not an asset tolerance.
   best=min(ab,key=lambda v:v["mean_abs"])
   parity=(best["mean_abs"]<=max(aa["mean_abs"],bb["mean_abs"])+1.0 and best["gt4_fraction"]<=max(aa["gt4_fraction"],bb["gt4_fraction"])+.01 and abs(med_a-med_b)<=temporal_med+1.0)
   gray=max(v["gray96_count"] for v in stb)<=max(v["gray96_count"] for v in sta)+(1 if name=="locked_grass_roi" else 896)
   ref_med=stat(old,mask)["median_luma"];ref_parity=abs(med_b-ref_med)<=abs(med_a-ref_med)+temporal_med+1.0
   record["metrics"][name]={"A_A":aa,"B_B":bb,"A_B_trials":ab,"A_B_best":best,"old_R4_vs_A":baseline,"old_R4_vs_B":postref,"pre_stats":sta,"post_stats":stb,"luma_drift":abs(med_a-med_b),"temporal_luma_drift":temporal_med,"temporal_parity":parity,"no_gray_regression":gray,"old_R4_luma_not_worse":ref_parity,"ok":parity and gray and ref_parity}
  result["matched_dynamic_world"][site]=record
result["all_dynamic_parity_gates"]=all(v["ok"] for r in result["matched_dynamic_world"].values() for v in r["metrics"].values())
(out/"a151-world-memory-score.json").write_text(json.dumps(result,indent=2)+"\n")
assert result["all_dynamic_parity_gates"],"actual matched world pixel parity held for manual review"
print("A151_WORLD_MEMORY_EXACT_GPU_DRY_WET_ROUTE_PASS",result["new_and_continue"])
