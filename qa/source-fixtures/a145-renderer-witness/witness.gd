extends SceneTree
const BUILDER=preload("res://grass_a57_field.gd")
const TILLER=preload("res://grass_a145_tiller.gd")
const CONTACT=preload("res://grass_a145_a74_contact_control.gdshader")
const A74=preload("res://grass_a74_leaf.gdshader")
const A67=preload("res://grass_a67_leaf.gdshader")
const SWATCH=preload("res://swatch.gdshader")
const SHA_A74="5c112d270889bf616cd5a7f1ddd3e5eb94e5c2a8a27b1387dfcff4de6d7a93f4"
const SHA_CONTACT="5c52da954f0ae31258bf504aa56678d048ea51f204b3d93b567406cc97df5bc9"
const TEX_PATH="res://assets/generated/grass-a24/"
const TEX_SHA={"bermuda-leaf-9-color.png":"f4bf4b190c12c36b3937122cff79e65cc2421ed09674314bd14891253476eb53","bermuda-leaf-9-normal.png":"b700bec0df928525a0faac34c434ee57b89e34684598d5a08f4c3beb5992a195","bermuda-leaf-10-color.png":"0d927b1b8d8c6accf5d594e43fc2b2bc9c68c7e5f8f97941e140adf6cd1ec13f","bermuda-leaf-10-normal.png":"1da41d4941dc59896cb6659318d22fd8b8d7a9965c61349909f359795dfaeea3"}
var vp:SubViewport
var stage:Node3D
var camera:Camera3D
var environment:Environment
var sun:DirectionalLight3D
var grassy:Node3D
var swatches:Node3D
var floor_node:MeshInstance3D
var scenes:Array=[]
var geometries:Array=[]
var textures:Array=[]
var captures:Array=[]
var panel_records:Array=[]
var marks:Dictionary={}
var original_params:Array=[]
var cover_tex:ImageTexture
var height_tex:ImageTexture
var out:String
func _initialize()->void:call_deferred("run")
func hash_array(a:Array)->String:return sha_bytes(var_to_bytes(a))
func sha_bytes(b:PackedByteArray)->String:
 var ctx:=HashingContext.new();ctx.start(HashingContext.HASH_SHA256);ctx.update(b);return ctx.finish().hex_encode()
func texture_receipt(tex:Texture2D)->Dictionary:
 var i:=tex.get_image()
 assert(i!=null)
 return {"path":tex.resource_path,"source_sha":FileAccess.get_sha256(tex.resource_path),"width":i.get_width(),"height":i.get_height(),"format":i.get_format(),"mips":i.get_mipmap_count(),"data_sha":sha_bytes(i.get_data()),"bytes":i.get_data_size()}
func build_source()->void:
 var gen:=BUILDER.new();gen.lawn=true
 var till:=TILLER.new()
 for tier in [0,1,2]:
  var group:=Node3D.new();grassy.add_child(group);group.visible=false
  for v in range(4):
   var original:ArrayMesh=gen.mesh_for(v,tier)
   var displayed:ArrayMesh=original
   var stats:Dictionary={}
   if tier==0:
    var built:Dictionary=till.build(original,v)
    assert(built.ok);displayed=built.mesh;stats=built.stats
   var tris:int=displayed.surface_get_array_index_len(0)/3
   assert(tris==[9240,2400,290][tier])
   var ars:=displayed.surface_get_arrays(0)
   var source_sha:=hash_array(original.surface_get_arrays(0))
   var data_sha:=hash_array(ars)
   var material:=ShaderMaterial.new();material.shader=CONTACT if tier==0 else A74
   var color_name:="bermuda-leaf-%d-color.png"%(9+v%2);var normal_name:="bermuda-leaf-%d-normal.png"%(9+v%2)
   var color_tex:=load(TEX_PATH+color_name) as Texture2D;var normal_tex:=load(TEX_PATH+normal_name) as Texture2D
   assert(color_tex and normal_tex)
   material.set_shader_parameter("leaf_color",color_tex);material.set_shader_parameter("leaf_normal",normal_tex)
   material.set_shader_parameter("lod",float(tier));material.set_shader_parameter("wetness",0.);material.set_shader_parameter("wind_strength",0.)
   if tier==0:
    # Synthetic all-eligible RG8 contact mask and flat RF height grid; only this
    # controlled source witness is synthetic, not accepted world mask/terrain.
    material.set_shader_parameter("exact_coverage",cover_tex);material.set_shader_parameter("coverage_corner",Vector2(-40.,-40.));material.set_shader_parameter("coverage_extent",Vector2(80.,80.));material.set_shader_parameter("physical_height_grid",height_tex);material.set_shader_parameter("height_corner",Vector2(-2.,-2.));material.set_shader_parameter("height_step",Vector2(4.,4.));material.set_shader_parameter("height_dimensions",Vector2i(2,2))
   displayed.surface_set_material(0,material)
   var n:=MeshInstance3D.new();n.mesh=displayed;n.position=Vector3(-.25+float(v%2)*.5,.042,-.25+float(v/2)*.5);n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;group.add_child(n)
   var exact_params:Dictionary={}
   for param in material.shader.get_shader_uniform_list():exact_params[param.name]=material.get_shader_parameter(param.name)
   scenes.append({"tier":tier,"node":n,"material":material,"source_shader":material.shader,"source_hash":data_sha,"exact_params":exact_params})
   geometries.append({"tier":tier,"variant":v,"triangles":tris,"original_decoded_array_sha":source_sha,"actual_decoded_array_sha":data_sha,"local_transform":str(n.transform),"bounds":str(displayed.get_aabb()),"tiller_stats":stats})
 gen.free()
func copy_shader(source:Shader,marker:bool)->Shader:
 var code:=source.code
 if marker:
  var start:=code.find("void fragment(){");assert(start>=0)
  var contact:bool=source==CONTACT
  code=code.substr(0,start)+"void fragment(){"+("if(root_valid<.5)discard;" if contact else "")+"ALBEDO=vec3(1.,0.,1.);}"
 var before:="render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;"
 assert(code.count(before)==1)
 code=code.replace(before,"render_mode unshaded,cull_disabled,diffuse_burley,specular_schlick_ggx;")
 var s:=Shader.new();s.code=code
 return s
func set_mode(tier:int,kind:String)->void:
 for i in range(grassy.get_child_count()):grassy.get_child(i).visible=i==tier
 for e in scenes:
  if e.tier!=tier:continue
  var mat:ShaderMaterial=e.material;var source:Shader=e.source_shader
  var key:=str(tier)+":"+kind
  if kind!="lit" and not marks.has(key):marks[key]=copy_shader(source,kind=="marker")
  var next:Shader=source if kind=="lit" else marks[key]
  mat.shader=next
  for p in e.exact_params:
   if e.exact_params[p]!=null:mat.set_shader_parameter(p,e.exact_params[p])
  assert(mat.get_shader_parameter("wetness")==0. and mat.get_shader_parameter("wind_strength")==0.)
  assert(hash_array(e.node.mesh.surface_get_arrays(0))==e.source_hash)
func lights(dir:float,amb:float)->void:
 sun.light_energy=dir;environment.ambient_light_energy=amb
func snap(tag:String,details:Dictionary)->void:
 for i in range(4):await RenderingServer.frame_post_draw
 var img:=vp.get_texture().get_image()
 assert(img.get_size()==Vector2i(1280,700))
 var file:=tag+".png"
 assert(img.save_png(out.path_join(file))==OK)
 details["tag"]=tag;details["file"]=file;details["camera"]=str(camera.global_transform);details["fov"]=camera.fov;details["projection"]=camera.projection;details["viewport"]=[img.get_width(),img.get_height()];details["frames"]=4;details["sun_energy"]=sun.light_energy;details["ambient_energy"]=environment.ambient_light_energy
 details["geometry_array_hashes_fixed"]=true;captures.append(details)
 print("A145_RENDERER_CAPTURE ",tag)
func quad()->ArrayMesh:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var ps:Array=[Vector3(-.24,-.24,0.),Vector3(.24,-.24,0.),Vector3(.24,.24,0.),Vector3(-.24,.24,0.)]
 var uvs:Array=[Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]
 for k in [0,1,2,0,2,3]:
  st.set_color(Color(.90,.86,.80,1.));st.set_normal(Vector3(0,0,1));st.set_uv(uvs[k]);st.add_vertex(ps[k])
 return st.commit()
func panels()->void:
 swatches.visible=true;grassy.visible=false;floor_node.visible=false
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=2.65
 camera.position=Vector3(0,0,4);camera.look_at(Vector3.ZERO)
 for row in range(4):
  var leafno:int=9+row%2;var level:int=0 if row<2 else 2
  var tex:=load(TEX_PATH+"bermuda-leaf-%d-color.png"%leafno) as Texture2D
  for mode in range(8):
   var n:=MeshInstance3D.new();n.mesh=quad();var mat:=ShaderMaterial.new();mat.shader=SWATCH;mat.set_shader_parameter("leaf_color",tex);mat.set_shader_parameter("leaf_unhinted",tex);mat.set_shader_parameter("mode",mode);mat.set_shader_parameter("mip",float(level));mat.set_shader_parameter("sample_uv",Vector2(.5,.5));n.material_override=mat;n.position=Vector3(-1.96+float(mode)*.56,.825-float(row)*.55,0);swatches.add_child(n)
   var p:Vector2=camera.unproject_position(n.global_position)
   panel_records.append({"index":row*8+mode,"leaf":leafno,"mip":level,"mode":mode,"pixel":[p.x,p.y]})
 lights(0.,0.)
 await snap("sampler-swatches",{"witness":"literal constants/source_color/unhinted/vertex color/A67-A74 exact equations"})
 swatches.visible=false;grassy.visible=true;floor_node.visible=true
 camera.projection=Camera3D.PROJECTION_PERSPECTIVE;camera.fov=60.
func pose(distance:float)->void:
 camera.position=Vector3(0.,1.6,sqrt(distance*distance-1.6*1.6));camera.look_at(Vector3(0.,0.,0.))
func run()->void:
 out=OS.get_environment("ELY_GRASS_OUT")
 if out.is_empty():out=ProjectSettings.globalize_path("res://out")
 DirAccess.make_dir_recursive_absolute(out)
 assert(FileAccess.get_sha256("res://grass_a74_leaf.gdshader")==SHA_A74 and FileAccess.get_sha256("res://grass_a145_a74_contact_control.gdshader")==SHA_CONTACT)
 for name in TEX_SHA:
  assert(FileAccess.get_sha256(TEX_PATH+name)==TEX_SHA[name])
  textures.append(texture_receipt(load(TEX_PATH+name) as Texture2D))
 vp=SubViewport.new();vp.size=Vector2i(1280,700);vp.own_world_3d=true;vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;vp.msaa_3d=Viewport.MSAA_DISABLED;vp.scaling_3d_scale=1.;vp.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED;vp.use_taa=false;root.add_child(vp)
 stage=Node3D.new();vp.add_child(stage)
 var world:=WorldEnvironment.new();environment=Environment.new();environment.background_mode=Environment.BG_COLOR;environment.background_color=Color("#303030");environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;environment.ambient_light_color=Color("#e6e6e5");environment.tonemap_mode=Environment.TONE_MAPPER_LINEAR;environment.tonemap_exposure=1.;world.environment=environment;stage.add_child(world)
 sun=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-52,-40,0);sun.light_color=Color("#f0f6f0");sun.shadow_enabled=false;stage.add_child(sun)
 camera=Camera3D.new();stage.add_child(camera);camera.current=true;camera.fov=60.
 grassy=Node3D.new();stage.add_child(grassy);swatches=Node3D.new();stage.add_child(swatches);swatches.visible=false
 var mask:=Image.create_empty(320,320,false,Image.FORMAT_RG8);mask.fill(Color(1,1,0,1));cover_tex=ImageTexture.create_from_image(mask)
 var grid:=Image.create_empty(2,2,false,Image.FORMAT_RF);grid.fill(Color(.042,0,0,1));height_tex=ImageTexture.create_from_image(grid)
 build_source()
 if DisplayServer.get_name()=="headless":
  var hf:=FileAccess.open(out.path_join("headless-receipt.json"),FileAccess.WRITE);hf.store_string(JSON.stringify({"actual_native_arrays":geometries,"textures":textures,"rendered":false,"source_only":true},"  "));hf.close();print("A145_HEADLESS_SOURCE_ONLY_PASS");quit(0);return
 var expected:=OS.get_environment("ELY_EXPECT_RENDERER");var device:Dictionary={"method":RenderingServer.get_current_rendering_method(),"driver":RenderingServer.get_current_rendering_driver_name(),"adapter":RenderingServer.get_video_adapter_name(),"vendor":RenderingServer.get_video_adapter_vendor(),"api_version":RenderingServer.get_video_adapter_api_version(),"adapter_type":RenderingServer.get_video_adapter_type(),"software_only":true}
 assert(expected in ["gl_compatibility","mobile"] and device.method==expected)
 assert("llvmpipe" in str(device.adapter).to_lower() or "lavapipe" in str(device.adapter).to_lower())
 assert((expected=="mobile" and device.driver=="vulkan") or (expected=="gl_compatibility" and device.driver.begins_with("opengl3")))
 floor_node=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(16,16);floor_node.mesh=plane;floor_node.position.y=.039;var fm:=StandardMaterial3D.new();fm.albedo_color=Color("#746c60");fm.roughness=1.;floor_node.material_override=fm;stage.add_child(floor_node)
 await panels()
 for tier in [0,1,2]:
  var d:float=[2.,4.,6.][tier];pose(d)
  lights(0.,0.);set_mode(tier,"marker");await snap("tier%d-marker"%tier,{"tier":tier,"mode":"marker","distance_m":d})
  set_mode(tier,"unlit");await snap("tier%d-unlit"%tier,{"tier":tier,"mode":"unlit","distance_m":d})
  set_mode(tier,"lit")
  if tier==0:
   lights(.9,0.);await snap("tier0-direct",{"tier":0,"mode":"direct","distance_m":d})
   lights(0.,.37);await snap("tier0-ambient",{"tier":0,"mode":"ambient","distance_m":d})
  lights(.9,.37);await snap("tier%d-both"%tier,{"tier":tier,"mode":"both","distance_m":d})
  if tier==0:await snap("tier0-both-repeat",{"tier":0,"mode":"both-repeat","distance_m":d})
 for e in scenes:
  assert(e.material.shader==e.source_shader and e.material.get_shader_parameter("wetness")==0. and e.material.get_shader_parameter("wind_strength")==0.)
  assert(hash_array(e.node.mesh.surface_get_arrays(0))==e.source_hash)
  for p in e.exact_params:assert(e.material.get_shader_parameter(p)==e.exact_params[p])
 var f:=FileAccess.open(out.path_join("renderer-receipt.json"),FileAccess.WRITE)
 f.store_string(JSON.stringify({"source_only":true,"actual_native":true,"device":device,"native_arrays":geometries,"textures":textures,"captures":captures,"panels":panel_records,"source_shader_restored":true,"synthetic_flat_contact_grid":true,"actual_estate":false,"user_lock_unchanged":true,"wetness":0.,"wind_strength":0.,"sky_changed":false,"viewport_msaa":vp.msaa_3d,"scale":vp.scaling_3d_scale,"tonemap_exposure":environment.tonemap_exposure},"  "));f.close()
 print("A145_DUAL_RENDERER_WITNESS_COMPLETE ",expected);quit(0)
