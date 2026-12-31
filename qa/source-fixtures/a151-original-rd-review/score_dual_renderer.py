"""Fail-closed actual dual-renderer original material fixture. This proves no whole world or Android acceptance."""
import pathlib,sys,json,hashlib,re
from PIL import Image
import numpy as np
P=pathlib.Path;root=P(sys.argv[1]);result={"fixture_only":True,"no_production_or_renderer_migration":True,"manual_visual_review_required":True,
"raw_source_reference_sha256":"f3e6a25fb6fc76feb56a4e90b8e0e988cd7de5cfa8cad52c5b054bf8be6e587d","renderers":{}}
def rgb(path):
 im=Image.open(path).convert("RGB");assert im.size==(1024,576),path
 return np.array(im,dtype=np.int16)
def sha(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def diff(a,b,mask):
 d=np.abs(a[mask]-b[mask])
 return {"mean_abs":float(d.mean()),"rgb_changed_gt3":float(np.any(d>3,axis=1).mean()),"exact":bool(np.all(d==0)),"max_abs":int(d.max())}
def cap(d,mask,bg):return float(np.any(np.abs(d[mask]-bg[mask])>3,axis=1).mean())
luma=lambda a,m:float(np.median(a[m]@np.array([.2126,.7152,.0722])))
all_proofs={}
for method in ("gl_compatibility","mobile"):
 p=root/method;d=json.loads((p/"proof.json").read_text());all_proofs[method]=d
 assert d["ok"] and d["actual_native"] and d["fixture_not_world"] and d["source_shader_not_modified"] and d["source_restored_exact"] and d["no_terrain3d"]
 assert d["actual_renderer"]==method and d["expected_renderer"]==method and d["actual_driver"]==("opengl3" if method=="gl_compatibility" else "vulkan")
 assert d["capabilities"]["ok"] and d["capabilities"]["actual_native"] and d["capabilities"]["rendering_device_present"]==(method=="mobile")
 if method=="gl_compatibility":
  s=(p/"glxinfo.txt").read_text()
  limits={}
  for name in ["GL_MAX_TEXTURE_IMAGE_UNITS","GL_MAX_VERTEX_TEXTURE_IMAGE_UNITS","GL_MAX_COMBINED_TEXTURE_IMAGE_UNITS","GL_MAX_TEXTURE_SIZE"]:
   m=re.findall(r"(?m)^\s*"+name+r"\s*=\s*(\d+)\s*$",s);assert m,name;limits[name]=min(map(int,m))
  d["external_gl_limits"]=limits
 else:
  assert d["capabilities"]["max_sampled_images_per_stage"]>=27 and d["capabilities"]["max_sampled_images_per_set"]>=27
 assert d["source_receipt"]["ok"] and d["source_receipt"]["all_mip_receipts_exact"] and len(d["source_receipt"]["actual"])==27
 assert d["source_before"]==d["source_after"] and d["physical_before"]==d["physical_after"] and len(d["physical_before"])==5
 tags=["dry-probe-on","dry-probe-off","wet-probe-off","wet-probe-on","dry-probe-restored","diagnostic-native-id-mask","diagnostic-native-background","dry-final-source-restored"]
 assert [r["tag"] for r in d["rows"]]==tags
 assert len({r["camera"] for r in d["rows"]})==len({r["probe"] for r in d["rows"]})==1
 assert [r["probe_mask"] for r in d["rows"]]==[3,0,0,3,3,0,0,3]
 assert [r["wetness"] for r in d["rows"]]==[0,0,d["source_wetness_historical_witness_only"],d["source_wetness_historical_witness_only"],0,0,0,0]
 im={t:rgb(p/(t+".png")) for t in tags}
 # Independently read all raw sample PNGs. Original canonical frame is first
 # of the fixed three, with no search for a convenient or converged frame.
 stable=d["stable_capture_contract"]
 assert stable["frames"]==[14,15,16] and stable["first_frame_min"]==14
 assert stable["actual_update_mode"]==0 and stable["same_mask_setter_after_all_assignments"] and stable["strict_rgb_equality"]
 atlas=stable["atlas_size_effective_setting"];layers=stable["roughness_layers_effective_setting"]
 assert atlas>0 and layers>0
 mip_levels=int(atlas).bit_length()
 bound=min(8,mip_levels) if method=="gl_compatibility" else min(layers,mip_levels)
 assert stable["mip_levels_upper_bound"]==mip_levels and stable["filter_steps_upper_bound"]==bound and bound+2<=14
 for row in d["rows"]:
  tag=row["tag"];samples=row["stable_frames"]
  assert row["full_rgb_exact"] and row["explicit_same_value_refresh_mask"]==row["probe_mask"]
  assert [s["frame_post_draw_since_refresh"] for s in samples]==[14,15,16]
  assert [s["png"] for s in samples]==[f"{tag}-f{n}.png" for n in (14,15,16)]
  assert all(s["mask"]==row["probe_mask"] and s["update_mode"]==0 for s in samples)
  for sample in samples:
   raw=rgb(p/sample["png"])
   assert hashlib.sha256(raw.astype(np.uint8).tobytes()).hexdigest()==sample["rgb_sha256"],sample["png"]
   assert np.array_equal(im[tag],raw),sample["png"]
 geo=rgb(p/"geometric-roi.png");idmask=im["diagnostic-native-id-mask"];bg=im["diagnostic-native-background"]
 ground=(geo[:,:,0]>128)&(idmask[:,:,0]>idmask[:,:,1]+50)&(idmask[:,:,2]>idmask[:,:,1]+50)
 road=ground&(geo[:,:,1]>128);natural=ground&~road
 chrome=(idmask[:,:,1]>idmask[:,:,0]+50)&(idmask[:,:,1]>idmask[:,:,2]+50)
 assert int(ground.sum())>10000 and int(road.sum())>100 and int(natural.sum())>3000 and int(chrome.sum())>300
 assert int(ground.sum())>.8*int((geo[:,:,0]>128).sum()),"actual rendered ID footprint not equivalent to exterior mask"
 # The actual renderer-specific background raster is the ground reveal witness,
 # not a guessed RGB96 value or a generated picture.
 visibility={k:cap(v,ground,bg) for k,v in im.items() if k.startswith(("dry","wet"))}
 visibility_road={k:cap(v,road,bg) for k,v in im.items() if k.startswith(("dry","wet"))}
 witness=diff(im["dry-probe-on"],im["dry-probe-off"],chrome)
 restore=diff(im["dry-probe-on"],im["dry-probe-restored"],ground)
 final=diff(im["dry-probe-on"],im["dry-final-source-restored"],ground)
 witness_restore=diff(im["dry-probe-on"],im["dry-final-source-restored"],chrome)
 full_restore=bool(np.array_equal(im["dry-probe-on"],im["dry-probe-restored"]) and np.array_equal(im["dry-probe-on"],im["dry-final-source-restored"]))
 off_wet=diff(im["dry-probe-off"],im["wet-probe-off"],natural)
 off_road_wet=diff(im["dry-probe-off"],im["wet-probe-off"],road)
 on_wet=diff(im["dry-probe-on"],im["wet-probe-on"],natural)
 on_road_wet=diff(im["dry-probe-on"],im["wet-probe-on"],road)
 texture_variation={k:{"natural_luma_std":float((im[k][natural]@np.array([.2126,.7152,.0722])).std()),"road_luma_std":float((im[k][road]@np.array([.2126,.7152,.0722])).std())} for k in ["dry-probe-off","dry-probe-on"]}
 common=witness["mean_abs"]>2. and witness["rgb_changed_gt3"]>.02 and restore["exact"] and final["exact"] and witness_restore["exact"] and full_restore and visibility["dry-probe-off"]>=.95 and visibility_road["dry-probe-off"]>=.95 and off_wet["mean_abs"]>1 and off_road_wet["mean_abs"]>1 and luma(im["wet-probe-off"],natural)<luma(im["dry-probe-off"],natural) and texture_variation["dry-probe-off"]["natural_luma_std"]>2 and texture_variation["dry-probe-off"]["road_luma_std"]>2
 if method=="gl_compatibility":
  # Diagnostic must reproduce missing original surface in GL with probe ON.
  ok=common and visibility["dry-probe-on"]<=.10 and visibility_road["dry-probe-on"]<=.10 and visibility["dry-probe-restored"]<=.10
 else:
  ok=common and all(visibility[k]>=.95 and visibility_road[k]>=.95 for k in ["dry-probe-on","wet-probe-on","dry-probe-restored","dry-final-source-restored"]) and texture_variation["dry-probe-on"]["natural_luma_std"]>2 and texture_variation["dry-probe-on"]["road_luma_std"]>2 and on_wet["mean_abs"]>1 and on_road_wet["mean_abs"]>1 and luma(im["wet-probe-on"],natural)<luma(im["dry-probe-on"],natural)
 result["renderers"][method]={"ok":ok,"actual_limits":d["capabilities"],"external_gl_limits":d.get("external_gl_limits"),"actual_texture_receipt_exact":True,"stable_probe_capture_verified":True,"stable_capture_contract":stable,"raw_frame_triplet_sha256":{row["tag"]:[s["rgb_sha256"] for s in row["stable_frames"]] for row in d["rows"]},"ground_pixels":int(ground.sum()),"road_pixels":int(road.sum()),"witness_pixels":int(chrome.sum()),"visibility_against_actual_background":visibility,"road_visibility":visibility_road,"actual_chrome_probe_effect":witness,"dry_restored_exact":restore,"final_restored_exact":final,"chrome_restored_exact":witness_restore,"full_original_raster_restored_exact":full_restore,"wet_off_natural":off_wet,"wet_off_road":off_road_wet,"wet_on_natural":on_wet,"wet_on_road":on_road_wet,"texture_variation":texture_variation,"memory_before_source":d["before_source_memory"],"memory_active_source":d["active_source_memory"],"native_raster_sha256":{k:sha(p/(k+".png")) for k in tags}}
assert all_proofs["gl_compatibility"]["source_receipt"]["actual"]==all_proofs["mobile"]["source_receipt"]["actual"]
assert all_proofs["gl_compatibility"]["actual_uniforms"]==all_proofs["mobile"]["actual_uniforms"]
assert all_proofs["gl_compatibility"]["rows"][0]["camera"]==all_proofs["mobile"]["rows"][0]["camera"]
result["source_27_exact_across_renderers"]=True
result["actual_gl_baseline_reproduced_and_mobile_visible"]=all(row["ok"] for row in result["renderers"].values())
(root/"dual-renderer-score.json").write_text(json.dumps(result,indent=2)+"\n")
assert result["actual_gl_baseline_reproduced_and_mobile_visible"],"HOLD exact native source: GL failure not reproduced, Mobile missing/flat/wet/probe or restore gate failed"
print("A151_ORIGINAL_RD_ACTUAL_DUAL_RENDERER_PASS")
