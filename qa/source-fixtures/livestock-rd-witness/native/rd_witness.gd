extends "res://shadow_control.gd"
var performance_rows:Array=[]
var device:Dictionary={}
func run()->void:
 var expected:=OS.get_environment("ELY_EXPECT_RENDERER")
 device={"method":RenderingServer.get_current_rendering_method(),"driver":RenderingServer.get_current_rendering_driver_name(),"adapter":RenderingServer.get_video_adapter_name(),"vendor":RenderingServer.get_video_adapter_vendor(),"api_version":RenderingServer.get_video_adapter_api_version(),"adapter_type":RenderingServer.get_video_adapter_type(),"software_only":true}
 assert(expected in ["gl_compatibility","mobile"] and device.method==expected,"silent renderer fallback")
 assert(("llvmpipe" in str(device.adapter).to_lower() or "lavapipe" in str(device.adapter).to_lower()),"explicit software witness, not physical Android")
 assert((expected=="mobile" and device.driver=="vulkan") or (expected=="gl_compatibility" and device.driver.begins_with("opengl3")))
 await super.run()
func snap(tag:String)->Image:
 var im:=await super.snap(tag)
 if tag in ["cow-111","dorper-111","cards-on-110"]:
  for i in range(5):await RenderingServer.frame_post_draw
  var samples:Array=[];var tick:=Time.get_ticks_usec()
  for i in range(24):
   await RenderingServer.frame_post_draw
   var now:=Time.get_ticks_usec();samples.append(float(now-tick)*.001);tick=now
  var ordered:=samples.duplicate();ordered.sort()
  performance_rows.append({"tag":tag,"n":samples.size(),"median_ms":(ordered[11]+ordered[12])*.5,"p95_ms":ordered[22],"raw_frame_wall_ms":samples})
  var f:=FileAccess.open(out.path_join("runtime-adapter-timing.json"),FileAccess.WRITE)
  f.store_string(JSON.stringify({"device":device,"same_host_1280x720":true,"scene_frame_wall_not_gpu_time":true,"rows":performance_rows},"  "));f.close()
 return im
func shadow_control_cards()->Dictionary:
 var controls:=await super.shadow_control_cards()
 controls["cast_shadow_witness"]=await cast_witness()
 return controls
func cast_witness()->Dictionary:
 # Separate physical receiver + source-facing occluder. Camera offset from sun
 # so the occluder cannot itself masquerade as a dark cast shadow.
 var target:=Vector3(0.,2.,0.);var direction:=vec(receipt.sky_parameters.solar_direction);var holder:=Node3D.new();add_child(holder);holder.global_position=target;holder.look_at(target-direction,Vector3.UP)
 var offset:=direction*cos(deg_to_rad(32.))+holder.global_basis.x*sin(deg_to_rad(32.));cam.global_position=target+offset*3.;cam.look_at(target,Vector3.UP)
 var receiver:=MeshInstance3D.new();var quad:=QuadMesh.new();quad.size=Vector2(.85,.85);receiver.mesh=quad;holder.add_child(receiver);receiver.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;receiver.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
 var material:=StandardMaterial3D.new();var img:=Image.create(4,4,false,Image.FORMAT_RGB8);img.fill(Color(188./255.,188./255.,188./255.));material.albedo_texture=ImageTexture.create_from_image(img);material.metallic=0.;material.metallic_specular=0.;material.roughness=1.;material.diffuse_mode=BaseMaterial3D.DIFFUSE_LAMBERT
 receiver.material_override=material
 var blocker:=MeshInstance3D.new();var box:=BoxMesh.new();box.size=Vector3(.20,.20,.10);blocker.mesh=box;holder.add_child(blocker);blocker.position=Vector3(0.,0.,.55);blocker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON;blocker.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
 var bm:=StandardMaterial3D.new();bm.albedo_color=Color(.13,.13,.13);bm.roughness=1.;bm.metallic_specular=0.;blocker.material_override=bm
 var ndot:=receiver.global_basis.z.dot(direction);assert(ndot>.99999)
 var mk:=StandardMaterial3D.new();mk.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mk.albedo_color=Color(1.,0.,1.);receiver.material_override=mk
 state(false,true,true);await snap("cast-witness-marker");receiver.material_override=material
 var a:=state(false,true,true);await snap("cast-witness-shadow-on")
 var b:=state(false,true,false);await snap("cast-witness-shadow-off")
 state(false,true,true);await snap("cast-witness-restored")
 holder.free();lighting(true,true,true);sun.shadow_enabled=true
 return {"actual_on":a,"actual_off":b,"receiver_normal_dot_sun":ndot,"occluder_size_m":[.2,.2,.1],"occluder_height_m":.55,"camera_sun_angle_deg":32,"actual_source_sun_shadow_restored":sun.shadow_enabled,"receiver_casts_no_shadow":true,"source_only":true}
