extends Node3D
## Actual native comparative fixture: original R5 Rev07 material only. No Terrain3D.
const SOURCE_SHA="f4e3780f22b81b6ebdc594d93af21d516f31a2150539bb278f26611297ddbcc7"
const REF_SHA="f3e6a25fb6fc76feb56a4e90b8e0e988cd7de5cfa8cad52c5b054bf8be6e587d"
const WET=0.393469340287367
const TILE=Rect2(-92.,-109.,38.,50.)
const PROTECTED=Rect2(-88.,-107.,31.,31.5)
const ROAD=Rect2(-65.,-65.,5.,6.)
var out:String
var ref:Dictionary
var mat:ShaderMaterial
var tile:MeshInstance3D
var probe:ReflectionProbe
var cam:Camera3D
var sphere:MeshInstance3D
var broad:StaticBody3D
var shape:CollisionShape3D
var rows:Array=[]
var report:Dictionary={}
func write_report()->void:
 var f:=FileAccess.open(out.path_join("proof.json"),FileAccess.WRITE)
 if f:f.store_string(JSON.stringify(report,"\t"));f.close()
func reject(reason:String)->void:
 report["ok"]=false;report["reason"]=reason;write_report()
 push_error("A151_ORIGINAL_RD_REJECTED "+reason);get_tree().quit(1)
func wait_draw(n:int=4)->void:
 for i in range(n):await RenderingServer.frame_post_draw
func memory()->Dictionary:
 return {"texture_bytes":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),"video_bytes":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED),"static_bytes":OS.get_static_memory_usage()}
func digest(data:PackedByteArray)->String:
 var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(data);return h.finish().hex_encode()
func actual_texture_row(name:String,t:Texture2D,qualifiers:String)->Dictionary:
 var im:=t.get_image()
 if not im or im.is_empty():return {}
 return {"name":name,"qualifiers":qualifiers,"image":{"path":t.resource_path,"size":str(im.get_size()),"format":im.get_format(),"mips":im.get_mipmap_count(),"bytes":im.get_data_size(),"sha256":digest(im.get_data())}}
func normalize_qualifiers(code:String)->Dictionary:
 var rx:=RegEx.new()
 assert(rx.compile("uniform\\s+sampler2D\\s+(\\w+)\\s*:\\s*([^;]+);")==OK)
 var rows2:Dictionary={}
 for m in rx.search_all(code):
  var hints:=m.get_string(2).replace(" ","").split(",");hints.sort()
  rows2[m.get_string(1)]=",".join(hints)
 return rows2
func texture_bank()->Dictionary:
 if FileAccess.get_sha256("res://actual-world-source.json")!=REF_SHA:return {"ok":false,"reason":"actual reference source SHA mismatch"}
 var parsed:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual-world-source.json"))
 if not parsed is Dictionary:return {"ok":false,"reason":"actual reference source unreadable"}
 ref=parsed
 if not ref.get("actual_world") or not ref.get("candidate_mapping_ready") or ref.source_shader_sha256!=SOURCE_SHA or ref.material_receipt.count!=27:return {"ok":false,"reason":"actual source contract missing"}
 var source:Shader=load("res://estate_a125r2_lawn_pbr_candidate.gdshader")
 if not source or source.code.sha256_text()!=SOURCE_SHA:return {"ok":false,"reason":"exact original shader changed"}
 mat=ShaderMaterial.new();mat.shader=source
 var qualifiers:=normalize_qualifiers(source.code)
 if qualifiers.size()!=27:return {"ok":false,"reason":"original sampler declarations changed"}
 var receipt:Array=[];var mismatches:Array=[]
 for expected in ref.material_receipt.textures:
  var name:String=expected.name;var image:Dictionary=expected.image;var t:Texture2D
  if not qualifiers.has(name) or qualifiers[name]!=str(expected.qualifiers):return {"ok":false,"reason":"exact original qualifiers changed "+name}
  if str(image.path).is_empty():
   var raw_path:="res://runtime-"+name+".bin"
   var raw:=FileAccess.get_file_as_bytes(raw_path)
   if raw.size()!=int(image.bytes) or digest(raw)!=str(image.sha256):return {"ok":false,"reason":"actual runtime texture payload mismatch "+name}
   var im:Image
   if name=="lawn_coverage125":im=Image.create_from_data(320,320,false,Image.FORMAT_RG8,raw)
   elif name=="lawn_pbr125":im=Image.create_from_data(1024,1024,true,Image.FORMAT_RGBA8,raw)
   else:return {"ok":false,"reason":"unexpected runtime texture "+name}
   if im.get_format()!=int(image.format) or im.get_mipmap_count()!=int(image.mips) or digest(im.get_data())!=str(image.sha256):return {"ok":false,"reason":"exact runtime image construction "+name}
   t=ImageTexture.create_from_image(im)
  else:t=load(str(image.path)) as Texture2D
  if not t:return {"ok":false,"reason":"actual imported map missing "+name}
  mat.set_shader_parameter(name,t)
  var row:=actual_texture_row(name,t,qualifiers[name])
  receipt.append(row)
  var same:bool=row.get("name")==name and row.get("qualifiers")==expected.qualifiers and row.get("image",{}).get("path")==image.path and row.get("image",{}).get("size")==image.size and int(row.get("image",{}).get("format",-1))==int(image.format) and int(row.get("image",{}).get("mips",-1))==int(image.mips) and int(row.get("image",{}).get("bytes",-1))==int(image.bytes) and row.get("image",{}).get("sha256")==image.sha256
  if not same:mismatches.append({"name":name,"expected":expected,"actual":row})
 return {"ok":mismatches.is_empty() and receipt.size()==27,"actual":receipt,"mismatches":mismatches,"all_mip_receipts_exact":mismatches.is_empty(),"reference_source_sha256":REF_SHA,"actual_gpu_bound_original_material":true}
func read_uniforms()->Dictionary:
 var values:Dictionary={}
 for k in ref.uniforms:
  var value:Variant=mat.get_shader_parameter(k)
  # Source null = actual unset. Default uniform values remain from unchanged
  # shader; never synthesize an override for an unset binding.
  values[k]=str(value) if value is Vector2 or value is Vector4 else value
 return values
func exact_uniforms()->bool:
 var actual:=read_uniforms()
 if actual.size()!=ref.uniforms.size():return false
 for k in ref.uniforms:
  var a:Variant=actual[k];var b:Variant=ref.uniforms[k]
  if typeof(a) in [TYPE_FLOAT,TYPE_INT] and typeof(b) in [TYPE_FLOAT,TYPE_INT]:
   if float(a)!=float(b):return false
  elif a!=b:return false
 return true
func bind_uniforms()->bool:
 var values:Dictionary=ref.uniforms
 for key in values:
  var value:Variant=values[key]
  if value==null:continue
  if key in ["lawn_mask_corner125","lawn_mask_size125","lawn_origin125","relief_center","relief_half_size"]:
   var s:String=str(value).trim_prefix("(").trim_suffix(")")
   var parts:=s.split(",");assert(parts.size()==2);value=Vector2(float(parts[0]),float(parts[1]))
  mat.set_shader_parameter(key,value)
 return exact_uniforms()==true
func floor_snapshot()->Dictionary:
 var plane:PlaneMesh=tile.mesh as PlaneMesh
 var box:BoxShape3D=shape.shape as BoxShape3D
 return {"tile_mesh_dimensions":str(plane.size),"tile_subdivisions":[plane.subdivide_width,plane.subdivide_depth],"tile_transform":str(tile.global_transform),"tile_material_id":tile.material_override.get_instance_id(),"tile_mesh_id":tile.mesh.get_instance_id(),"tile_layer":tile.layers,"tile_cast":tile.cast_shadow,"tile_visible":tile.visible,"floor_transform":str(broad.global_transform),"floor_dimensions":str(box.size),"floor_shape_id":shape.shape.get_instance_id(),"floor_collision_layer":broad.collision_layer,"floor_collision_mask":broad.collision_mask,"floor_enabled":not shape.disabled}
func physical_rays()->Array:
 var a:Array=[]
 for xy in [Vector2(-90,-80),Vector2(-85,-70),Vector2(-70,-70),Vector2(-62,-62),Vector2(-64,-64)]:
  var p:=Vector3(xy.x,.04,xy.y)
  var q:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*2.,p-Vector3.UP*2.)
  var h:=get_world_3d().direct_space_state.intersect_ray(q)
  if h.is_empty() or h.collider!=broad or absf(h.position.y-.04)>.0001:return []
  a.append({"xz":str(xy),"height":h.position.y,"normal":str(h.normal),"owner":broad.get_instance_id()})
 return a
# Retain UPDATE_ONCE and original atlas. Every capture explicitly dirties the
# probe only after material/visibility/wetness/mask assignments. Godot 4.8
# performs cube capture then mip filtering across frames, not atomically.
const STABLE_CAPTURE_FRAMES=[14,15,16]
func capture(tag:String)->bool:
 var requested_mask:=probe.reflection_mask
 probe.reflection_mask=requested_mask
 var stable:Array=[]
 var first_sha:String=""
 var all_equal:bool=true
 for frame_number in STABLE_CAPTURE_FRAMES:
  await wait_draw(14 if frame_number==14 else 1)
  var im:=get_viewport().get_texture().get_image()
  if not im or im.get_size()!=Vector2i(1024,576):return false
  im.convert(Image.FORMAT_RGB8)
  var pixel_sha:=digest(im.get_data())
  var sample_name:="%s-f%d.png"%[tag,frame_number]
  if im.save_png(out.path_join(sample_name))!=OK:return false
  stable.append({"frame_post_draw_since_refresh":frame_number,"rgb_sha256":pixel_sha,"png":sample_name,"mask":probe.reflection_mask,"update_mode":probe.update_mode})
  if frame_number==14:
   first_sha=pixel_sha
   if im.save_png(out.path_join(tag+".png"))!=OK:return false
  else:all_equal=all_equal and pixel_sha==first_sha
 rows.append({"tag":tag,"size":[1024,576],"camera":str(cam.global_transform),"probe":str(probe.global_transform),"probe_mask":probe.reflection_mask,"wetness":mat.get_shader_parameter("wetness"),"texture_bytes":memory().texture_bytes,"video_bytes":memory().video_bytes,"explicit_same_value_refresh_mask":requested_mask,"stable_frames":stable,"full_rgb_exact":all_equal})
 report["rows"]=rows
 write_report()
 if not all_equal:return false
 print("A151_ORIGINAL_RD_CAPTURE ",tag)
 return true
func unshaded(c:Color)->StandardMaterial3D:
 var m:=StandardMaterial3D.new();m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;m.albedo_color=c
 return m
func geometry_mask()->bool:
 # Deterministic geometric mask from the actual camera/plane intersection.
 # Red = visible exterior (protected A57 deliberately not evaluated).
 # Green = road patch within exterior. Actual native ID-mask separately
 # excludes chrome/shadow witness geometry; no synthetic PBR visuals.
 var im:=Image.create(1024,576,false,Image.FORMAT_RGBA8)
 var exterior:=0;var road_count:=0
 for y in range(576):
  for x in range(1024):
   var uv:=Vector2(x+.5,y+.5)
   var ro:=cam.project_ray_origin(uv);var rd:=cam.project_ray_normal(uv)
   if rd.y>=-0.00001:continue
   var dist:float=(.04-ro.y)/rd.y
   if dist<=0.:continue
   var p:=ro+rd*dist;var q:=Vector2(p.x,p.z)
   if TILE.has_point(q) and not PROTECTED.has_point(q):
    var road:bool=ROAD.has_point(q);im.set_pixel(x,y,Color(1.,1. if road else 0.,0.,1.));exterior+=1
    if road:road_count+=1
 report["geometric_mask"]={"exterior_pixels":exterior,"road_pixels":road_count,"protected_a57_excluded":true,"actual_camera_rays":true}
 return exterior>10000 and road_count>100 and im.save_png(out.path_join("geometric-roi.png"))==OK
func actual_limits(method:String)->Dictionary:
 var rd:=RenderingServer.get_rendering_device()
 var row:Dictionary={"method":method,"driver":RenderingServer.get_current_rendering_driver_name(),"adapter":RenderingServer.get_video_adapter_name(),"vendor":RenderingServer.get_video_adapter_vendor(),"api":RenderingServer.get_video_adapter_api_version(),"actual_native":DisplayServer.get_name()!="headless","rendering_device_present":rd!=null}
 if method=="mobile":
  if not rd or row.driver!="vulkan":return {"ok":false,"actual":row}
  row["max_sampled_images_per_stage"]=rd.limit_get(RenderingDevice.LIMIT_MAX_TEXTURES_PER_SHADER_STAGE)
  row["max_samplers_per_stage"]=rd.limit_get(RenderingDevice.LIMIT_MAX_SAMPLERS_PER_SHADER_STAGE)
  row["max_sampled_images_per_set"]=rd.limit_get(RenderingDevice.LIMIT_MAX_TEXTURES_PER_UNIFORM_SET)
  row["max_samplers_per_set"]=rd.limit_get(RenderingDevice.LIMIT_MAX_SAMPLERS_PER_UNIFORM_SET)
  row["max_texture_2d"]=rd.limit_get(RenderingDevice.LIMIT_MAX_TEXTURE_SIZE_2D)
  row["max_texture_array_layers"]=rd.limit_get(RenderingDevice.LIMIT_MAX_TEXTURE_ARRAY_LAYERS)
  row["ok"]=row.max_sampled_images_per_stage>=27 and row.max_sampled_images_per_set>=27 and row.max_samplers_per_stage>0 and row.max_samplers_per_set>0 and row.max_texture_2d>=2048
 else:row["ok"]=method=="gl_compatibility" and row.driver=="opengl3" and rd==null
 return row
func _ready()->void:
 out=OS.get_environment("ELY_A151_ORIGINAL_RD_OUT")
 if out.is_empty():out="user://a151-original-rd"
 DirAccess.make_dir_recursive_absolute(out)
 var expected:String=OS.get_environment("ELY_A151_ORIGINAL_RD_RENDERER")
 var method:=RenderingServer.get_current_rendering_method()
 report={"fixture_not_world":true,"source_shader_not_modified":true,"no_terrain3d":not ClassDB.class_exists("Terrain3D"),"expected_renderer":expected,"actual_renderer":method,"actual_driver":RenderingServer.get_current_rendering_driver_name(),"source_wetness_historical_witness_only":WET,"fixed_fixture_lighting":true}
 if DisplayServer.get_name()=="headless" or method!=expected or method not in ["mobile","gl_compatibility"] or not report.no_terrain3d:reject("actual renderer fallback or unexpected extension");return
 get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_DISABLED
 var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color(.23,.36,.57);env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color.WHITE;env.environment.ambient_light_energy=.37;add_child(env)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-65.,-30.,0.);sun.light_energy=1.2;sun.shadow_enabled=true;add_child(sun)
 cam=Camera3D.new();cam.position=Vector3(-61.5,2.6,-60.5);cam.fov=75.;cam.cull_mask=3;add_child(cam);cam.look_at(Vector3(-72.,.04,-72.),Vector3.UP);cam.current=true
 await wait_draw(4)
 report["before_source_memory"]=memory()
 report["capabilities"]=actual_limits(method);write_report()
 if not report.capabilities.ok:reject("actual renderer/descriptor limits could not satisfy source");return
 var bank:=texture_bank();report["source_receipt"]=bank;write_report()
 if not bank.ok:reject("exact original source texture import receipt not met");return
 if not bind_uniforms():report["actual_uniforms"]=read_uniforms();reject("actual original shader uniform receipt differs");return
 report["actual_uniforms"]=read_uniforms()
 tile=MeshInstance3D.new();tile.name="Rev07_M1_CourtyardRelief";var plane:=PlaneMesh.new();plane.size=Vector2(38.,50.);plane.subdivide_width=95;plane.subdivide_depth=125;tile.mesh=plane;tile.material_override=mat;tile.position=Vector3(-73.,.04,-84.);tile.layers=1;tile.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON;add_child(tile)
 broad=StaticBody3D.new();broad.name="CanonicalHydroCourtyardFloorBox";broad.position=Vector3(0.,-.09,-63.5);shape=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(394.,.26,117.);shape.shape=box;broad.add_child(shape);add_child(broad)
 # One deliberately synthetic chrome reflection witness, inside the same
 # actual probe as the exact terrain. The red card is reflection-capture
 # only (layer4), not directly visible to the normal camera (layers1/2).
 sphere=MeshInstance3D.new();var sm:=SphereMesh.new();sm.radius=.42;sm.height=.84;sm.radial_segments=64;sm.rings=32;sphere.mesh=sm;var chrome:=StandardMaterial3D.new();chrome.albedo_color=Color(.83,.86,.9);chrome.metallic=1.;chrome.roughness=.12;sphere.material_override=chrome;sphere.position=Vector3(-66.3,.7,-65.6);sphere.layers=2;add_child(sphere)
 var card:=MeshInstance3D.new();var panel:=BoxMesh.new();panel.size=Vector3(.12,2.5,3.);card.mesh=panel;card.material_override=unshaded(Color(1.,.08,.03));card.position=Vector3(-70.,1.,-66.8);card.layers=4;card.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(card)
 probe=ReflectionProbe.new();probe.size=Vector3(8.2,3.5,4.1);probe.position=Vector3(-68.,1.,-66.8);probe.cull_mask=7;probe.reflection_mask=3;probe.update_mode=ReflectionProbe.UPDATE_ONCE;add_child(probe)
 var atlas_size:=int(ProjectSettings.get_setting_with_override("rendering/reflections/reflection_atlas/reflection_size"))
 var roughness_layers:=int(ProjectSettings.get_setting_with_override("rendering/reflections/sky_reflections/roughness_layers"))
 if atlas_size<=0 or roughness_layers<=0:reject("invalid original reflection settings");return
 var mip_levels:int=1
 var level_size:=atlas_size
 while level_size>1:
  level_size=level_size>>1
  mip_levels+=1
 # Conservative upper bound includes first cube render plus next presented
 # frame. GL caps roughness mip work at 8; RD uses min(roughness, mips).
 var filter_steps_bound:int=mini(8,mip_levels) if method=="gl_compatibility" else mini(roughness_layers,mip_levels)
 report["stable_capture_contract"]={"frames":STABLE_CAPTURE_FRAMES,"atlas_size_effective_setting":atlas_size,"roughness_layers_effective_setting":roughness_layers,"mip_levels_upper_bound":mip_levels,"filter_steps_upper_bound":filter_steps_bound,"first_frame_min":14,"actual_update_mode":probe.update_mode,"same_mask_setter_after_all_assignments":true,"strict_rgb_equality":true}
 if filter_steps_bound+2>14:reject("original probe needs more than bounded 14-frame pre-roll");return
 await get_tree().physics_frame;await get_tree().physics_frame
 var physical:=physical_rays()
 if physical.size()!=5:reject("canonical source floor ray proof failed");return
 var before:=floor_snapshot();var cam_pose:=cam.global_transform;var probe_pose:=probe.global_transform
 report["physical_before"]=physical;report["source_before"]=before;report["probe_contract"]={"size":str(probe.size),"position":str(probe.global_position),"mask":probe.reflection_mask,"cull_mask":probe.cull_mask,"update_mode":probe.update_mode,"witness_reflection_only_card":true,"camera_mask":cam.cull_mask}
 if not geometry_mask():reject("actual exterior/road geometric mask insufficient");return
 if not await capture("dry-probe-on"):reject("native dry original probe-on capture unavailable");return
 report["active_source_memory"]=memory()
 probe.reflection_mask=0
 if not await capture("dry-probe-off"):reject("native dry original probe-off capture unavailable");return
 mat.set_shader_parameter("wetness",WET)
 if not await capture("wet-probe-off"):reject("native wet original probe-off capture unavailable");return
 probe.reflection_mask=3
 if not await capture("wet-probe-on"):reject("native wet original probe-on capture unavailable");return
 mat.set_shader_parameter("wetness",0.)
 if not await capture("dry-probe-restored"):reject("native restored original capture unavailable");return
 # Actual rendered geometry ID mask plus background witness, diagnostic only.
 # No original material/source geometry change is accepted in final state.
 probe.reflection_mask=0
 tile.material_override=unshaded(Color(1.,0.,1.));sphere.material_override=unshaded(Color(0.,1.,0.))
 if not await capture("diagnostic-native-id-mask"):reject("actual native ID mask capture unavailable");return
 tile.hide();sphere.hide()
 if not await capture("diagnostic-native-background"):reject("actual native background capture unavailable");return
 tile.material_override=mat;sphere.material_override=chrome;tile.show();sphere.show();probe.reflection_mask=3
 if not await capture("dry-final-source-restored"):reject("native final source capture unavailable");return
 await get_tree().physics_frame
 var after:=floor_snapshot();var rays:=physical_rays()
 report["source_after"]=after;report["physical_after"]=rays;report["rows"]=rows
 report["source_restored_exact"]=before==after and physical==rays and cam_pose==cam.global_transform and probe_pose==probe.global_transform and probe.reflection_mask==3 and mat.shader.code.sha256_text()==SOURCE_SHA and exact_uniforms() and sphere.material_override==chrome
 report["actual_native"]=true;report["ok"]=report.source_restored_exact
 write_report()
 if not report.ok:reject("exact original material/geometry/physical restore failed");return
 print("A151_ORIGINAL_RD_NATIVE_CAPTURED ",method," ",rows.size());get_tree().quit(0)
