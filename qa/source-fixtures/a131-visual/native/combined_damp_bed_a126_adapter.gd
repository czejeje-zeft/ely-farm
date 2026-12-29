extends RefCounted
## Optional exact A126 damp-bed source lane. Only loaded by the combined
## native QA when explicitly requested; no dependency when skipped.
const Litter=preload("res://ground_litter_a126_binding.gd")
var litter:Litter=Litter.new()
var rows:Array=[]
func sample_clamped(im:Image,uv:Vector2)->Color:
 var q:=uv*Vector2(im.get_size())-Vector2(.5,.5);var x:=floori(q.x);var y:=floori(q.y);var f:=q-Vector2(x,y)
 var a:=im.get_pixel(clampi(x,0,im.get_width()-1),clampi(y,0,im.get_height()-1))
 var b:=im.get_pixel(clampi(x+1,0,im.get_width()-1),clampi(y,0,im.get_height()-1))
 var c:=im.get_pixel(clampi(x,0,im.get_width()-1),clampi(y+1,0,im.get_height()-1))
 var d:=im.get_pixel(clampi(x+1,0,im.get_width()-1),clampi(y+1,0,im.get_height()-1))
 return a.lerp(b,f.x).lerp(c.lerp(d,f.x),f.y)
func actual_mask_proof(w:Variant)->Dictionary:
 var ctl_tex:Texture2D=w.micro60.base_mat.get_shader_parameter("detail_control")
 var contact_tex:Texture2D=w.micro60.base_mat.get_shader_parameter("slab_contact")
 var ctl:=ctl_tex.get_image();var contact:=contact_tex.get_image();var him:Image=litter.maps.litter_height126.get_image()
 if ctl.is_compressed():ctl.decompress()
 if contact.is_compressed():contact.decompress()
 var cnt:=0;var protected:=0;var max_height:=0.;var min_positive:=INF;var excluded:=0
 for z in ctl.get_height():
  for x in ctl.get_width():
   var uv:Vector2=Vector2(x+.5,z+.5)/Vector2(ctl.get_size())
   var c:=ctl.get_pixel(x,z);var stone:=maxf(c.a,sample_clamped(contact,uv).r)
   var weight:=Litter.bed_mask(c.r,c.g,c.b,stone)
   var p:Vector2=w.ground57.min_corner+uv*w.ground57.extent
   var delta:=Litter.sample_height(him,p/1.3)*weight
   assert(delta>=0. and delta<=.008001)
   if maxf(maxf(c.g,c.b),stone)>.005:
    assert(is_zero_approx(delta));protected+=1
   if c.r<=.45:
    assert(is_zero_approx(delta));excluded+=1
   if delta>.000001:cnt+=1;max_height=maxf(max_height,delta);min_positive=minf(min_positive,delta)
 assert(cnt>0 and protected>0)
 return {"actual_control_size":[ctl.get_width(),ctl.get_height()],"actual_contact_size":[contact.get_width(),contact.get_height()],"actual_mask_source_samples":ctl.get_width()*ctl.get_height(),"authorized_positive_samples":cnt,"protected_zero_samples":protected,"nonbed_zero_samples":excluded,"max_relative_visual_delta_m":max_height,"min_positive_delta_m":min_positive,"source_root_safe_lower_bound_not_decreased":true}

func uniforms(mats:Array[ShaderMaterial])->Array:
 var result:Array=[]
 for m in mats:
  var params:Dictionary={}
  for p in m.shader.get_shader_uniform_list():params[p.name]=m.get_shader_parameter(p.name)
  result.append({"id":m.get_instance_id(),"shader_id":m.shader.get_instance_id(),"shader_path":m.shader.resource_path,"uniforms":params})
 return result
func shot(w:Variant,out:String,id:String)->bool:
 for i in range(6):await RenderingServer.frame_post_draw
 var samples:Array[float]=[];var last:=Time.get_ticks_usec()
 for i in range(8):
  await RenderingServer.frame_post_draw
  var now:=Time.get_ticks_usec();samples.append(float(now-last)/1000.);last=now
 samples.sort()
 var vp:Viewport=w.get_viewport();var im:=vp.get_texture().get_image()
 if not im or im.is_empty() or im.save_png(out.path_join(id+".png"))!=OK:return false
 rows.append({"id":id,"actual_size":[im.get_width(),im.get_height()],"median_frame_ms":(samples[3]+samples[4])*.5,"sample_frame_ms":samples,"scale":vp.scaling_3d_scale,"msaa":vp.msaa_3d,"camera":str(vp.get_camera_3d().global_transform),"clock":w.simulation_climate.precise_local_unix(),"draws":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)})
 print("A126_ACTUAL_DAMP_BED_VIEW ",id)
 return true
func run(w:Variant,s:Dictionary)->Dictionary:
 var out:String=w.combined_out.path_join("a126-damp-bed-source")
 DirAccess.make_dir_recursive_absolute(out)
 var mats:Array[ShaderMaterial]=[w.micro60.base_mat,w.micro60.near_mat,w.micro60.medium_mat]
 var info:=litter.setup_mats(mats)
 if not info.ok:return {"ok":false,"restored":true,"capture_count":0,"reason":"exact_A125R2_source_required","detail":info}
 var mask_proof:=actual_mask_proof(w)
 if mask_proof.is_empty():return {"ok":false,"restored":true,"capture_count":0,"reason":"actual_mask_proof_failed"}
 # Same actual game camera as original A126 damp-bed QA.
 await w.staged_view(Vector2(125.3,47.4),w.geometry.v(123.3,42.4,1.76))
 w.refresh_stage()
 var cam:Camera3D=w.get_viewport().get_camera_3d()
 var pose:=cam.global_transform
 var sites:Array=w.lawn_a54.sites.duplicate(true)
 var stone:Dictionary=w.stone60.proof()
 var collision:int=w.ground57.mesh_node.get_child(0).get_instance_id()
 var before:=uniforms(mats);var clock:float=w.simulation_climate.precise_local_unix()
 var ok_before:=await shot(w,out,"before-damp-source")
 litter.set_enabled(true)
 var ok_after:=await shot(w,out,"after-damp-source")
 var parity:bool=cam.global_transform.is_equal_approx(pose) and sites==w.lawn_a54.sites and stone==w.stone60.proof() and collision==w.ground57.mesh_node.get_child(0).get_instance_id() and is_equal_approx(clock,w.simulation_climate.precise_local_unix()) and w.lights_a55.fixture_count==45 and w.home.house.facade_a55_proof().all_wall_surfaces_exact_material and w.garden_proof113r2.native_selected_count==24
 for i in mats.size():parity=parity and mats[i].get_instance_id()==before[i].id
 # Restore exact original source shader and every uniform before returning.
 litter.set_enabled(false)
 var restore_ok:=uniforms(mats)==before
 for m in mats:restore_ok=restore_ok and m.shader.resource_path==Litter.SOURCE
 var ok:bool=ok_before and ok_after and parity and restore_ok and rows.size()==2
 var proof:Dictionary={"actual_native":true,"source":info,"source_mask_proof":mask_proof,"actual_cloud_pct":s.cloud_cover_pct,"actual_ghi":s.solar_wm2,"same_camera":parity,"same_facade":parity,"same_collision":parity,"same_stones":parity,"source_restored":restore_ok,"views":rows,"visual_acceptance_pending":true,"capture_frame_samples":8}
 var f:=FileAccess.open(out.path_join("proof.json"),FileAccess.WRITE)
 if f:f.store_string(JSON.stringify(proof,"\t"));f.close()
 if ok:print("A126_ACTUAL_DAMP_BED_DONE")
 return {"ok":ok,"restored":restore_ok and parity,"capture_count":rows.size(),"proof_folder":"a126-damp-bed-source","source_mask_proof":mask_proof}
