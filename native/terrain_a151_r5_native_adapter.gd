extends Node3D
## A151 exact accepted R5 geometry and dry material. Native extension optional until opt-in.
var terrain:Variant
var source_tile:MeshInstance3D
var active:=false
var wet_shader:Shader
var generated_shader_sha:String
var live_wetness:float=-1.
const RAW="res://assets/terrain-a151/"
func closed(r:Rect2,xz:Vector2)->bool:
 return xz.x>=r.position.x and xz.x<=r.end.x and xz.y>=r.position.y and xz.y<=r.end.y
func protected_core(r:Rect2,p:Vector2)->bool:
 return p.x>r.position.x+.5 and p.x<r.end.x-.5 and p.y>r.position.y+.5 and p.y<r.end.y-.5
func protected_boundary(r:Rect2,p:Vector2)->bool:
 return closed(r,p) and (p.x==r.position.x or p.x==r.end.x or p.y==r.position.y or p.y==r.end.y)
func install(cam:Camera3D,tile:MeshInstance3D,binding:Dictionary,target:Rect2,protected:Rect2,a57:MeshInstance3D)->Dictionary:
 var root:String=RAW
 if not ClassDB.class_exists("Terrain3D") or not ClassDB.class_exists("Terrain3DTextureAsset"):return {"ok":false,"reason":"pinned Terrain3D classes unavailable"}
 source_tile=tile
 var required:Array[String]=["height.rf","control.rf","grass-albedo-height.png","earth-albedo-height.png","road-albedo-height.png","grass-normal-roughness.png","earth-normal-roughness.png","road-normal-roughness.png"]
 var r2:bool=binding.variant=="r2"
 if r2:
  if binding.get("color_mode") not in ["source-dry","fixed-wet-witness"]:return {"ok":false,"reason":"explicit R2 color witness mode required"}
  required.append("color-dry.rgba" if binding.color_mode=="source-dry" else "color-wet.rgba")
 if binding.outputs.size()!=required.size():return {"ok":false,"reason":"exact candidate output count mismatch"}
 for rel in required:
  if not binding.outputs.has("a139-world-pilot/"+rel):return {"ok":false,"reason":"candidate output missing "+rel}
 if not global_transform.is_equal_approx(Transform3D.IDENTITY):return {"ok":false,"reason":"candidate coordinate origin not identity"}
 if not is_instance_valid(a57) or not a57.is_visible_in_tree():return {"ok":false,"reason":"actual A57 source visual owner unavailable"}
 var actual_a57:AABB=a57.global_transform*a57.get_aabb()
 var actual_rect:=Rect2(actual_a57.position.x,actual_a57.position.z,actual_a57.size.x,actual_a57.size.z)
 var policy:Dictionary=binding.get("protected_underlap_policy",{})
 if actual_rect!=protected or policy.get("width_m")!=.5 or policy.get("inner_offset_below_base_m")!=.002 or not policy.get("core_not_visible",false):return {"ok":false,"reason":"protected A57 underlap policy/source bounds mismatch"}
 var source_visual_floor:float=float(policy.get("source_a57_visual_floor_y",-INF))
 if not is_equal_approx(actual_a57.position.y,float(policy.source_a57_y_min)) or not is_equal_approx(actual_a57.end.y,float(policy.source_a57_y_max)) or source_visual_floor>actual_a57.position.y+.000001 or source_visual_floor-tile.global_position.y<.0005:return {"ok":false,"reason":"source A57 visual underlap z clearance unavailable"}

 terrain=ClassDB.instantiate("Terrain3D");terrain.name="A139MappedCourtyardTerrainVisual_ONLY"
 terrain.free_editor_textures=false
 add_child(terrain);terrain.set_camera(cam);terrain.region_size=128;terrain.vertex_spacing=.5;terrain.collision_mode=0
 terrain.ocean_enabled=false
 terrain.set("cast_shadows",int(tile.cast_shadow))
 # Terrain3D reserves the mouse layer 32; runtime camera sees exact source 1-20 layers.
 # Preparation layer cannot be seen by normal camera or reflection probe.
 terrain.render_layers=(1<<31)
 if (terrain.render_layers&1048575)!=0 or int(terrain.cast_shadows)!=int(tile.cast_shadow) or terrain.collision_mode!=0:return {"ok":false,"reason":"staging render layer or collider policy mismatch"}
 terrain.material.world_background=0;terrain.material.auto_shader_enabled=false;terrain.material.show_checkered=false
 var textures:Array=Array([],TYPE_OBJECT,&"Terrain3DTextureAsset",null)
 var specs:Array=[["grass",.7142857],["earth",1./2.3],["road",.5]]
 for i in range(specs.size()):
  var a:Variant=ClassDB.instantiate("Terrain3DTextureAsset");a.id=i;a.name=str(specs[i][0]);a.uv_scale=float(specs[i][1]);a.detiling_rotation=0.;a.detiling_shift=0.;a.normal_depth=.9
  var al:=Image.new();var nr:=Image.new()
  if al.load_png_from_buffer(FileAccess.get_file_as_bytes(root+a.name+"-albedo-height.png.bin"))!=OK or nr.load_png_from_buffer(FileAccess.get_file_as_bytes(root+a.name+"-normal-roughness.png.bin"))!=OK:return {"ok":false,"reason":"offline packed PNG decode"}
  if not al or not nr or al.get_size()!=Vector2i(2048,2048) or nr.get_size()!=al.get_size():return {"ok":false,"reason":"candidate material map dimensions"}
  al.convert(Image.FORMAT_RGBA8);nr.convert(Image.FORMAT_RGBA8)
  if al.generate_mipmaps()!=OK or nr.generate_mipmaps()!=OK:return {"ok":false,"reason":"candidate mip generation"}
  a.albedo_texture=ImageTexture.create_from_image(al);a.normal_texture=ImageTexture.create_from_image(nr);textures.append(a)
 terrain.assets.set_texture_list(textures)
 var hbytes:PackedByteArray=FileAccess.get_file_as_bytes(root+"height.rf.bin")
 var cbytes:PackedByteArray=FileAccess.get_file_as_bytes(root+"control.rf.bin")
 if hbytes.size()!=256*256*4 or cbytes.size()!=hbytes.size():return {"ok":false,"reason":"exact grid byte count"}
 var height:Image=Image.create_from_data(256,256,false,Image.FORMAT_RF,hbytes)
 var control:Image=Image.create_from_data(256,256,false,Image.FORMAT_RF,cbytes)
 var color:Image=null
 if r2:
  var colbytes:PackedByteArray=FileAccess.get_file_as_bytes(root+str(required.back())+".bin")
  if colbytes.size()!=hbytes.size():return {"ok":false,"reason":"candidate color map size"}
  color=Image.create_from_data(256,256,false,Image.FORMAT_RGBA8,colbytes)
 var images:Array[Image]=[height,control,color]
 terrain.data.import_images(images,Vector3(-128.,0.,-128.))
 await get_tree().process_frame
 # The Terrain3D shader is created by initialized assets/imported grid. Match
 # the actual successful R2 native pilot ordering; reject unset scalar.
 if r2:
  terrain.material.set_shader_param("blend_sharpness",.12);terrain.material.macro_variation_enabled=false
  var blend:Variant=terrain.material.get_shader_param("blend_sharpness")
  if not blend is float or not is_equal_approx(float(blend),.12) or terrain.material.macro_variation_enabled:return {"ok":false,"reason":"R2 material scalar mismatch or unavailable after native region init","actual":blend}
 if terrain.data.get_regions_active().size()!=4 or terrain.assets.get_texture_count()!=3 or terrain.collision_mode!=0:return {"ok":false,"reason":"actual region/texture/collision setup mismatch"}
 # Native Terrain3D control lookup, not merely CPU output mask. Rendering hole
 # triangles can erode at the vertex boundary; pixel-mask review remains separate.
 var exterior_min:float=INF;var exterior_max:float=-INF;var underlay_min:float=INF;var underlay_max:float=-INF;var exterior_points:int=0;var underlay_boundary:int=0;var underlay_inner:int=0;var underlay_height_bad:int=0;var protected_core_visible:int=0;var exterior_cells:int=0;var exterior_missing_cells:int=0;var tp:int=0;var fp:int=0;var fn:int=0;var road_points:int=0;var road_id_bad:int=0;var road_height_bad:int=0;var nonroad_points:int=0;var nonroad_id_bad:int=0;var min_h:float=INF;var max_h:float=-INF
 var slopes:Array[float]=[];var edges:Array[float]=[];var expected_count:int=0
 var heights:Dictionary={}
 for z in range(256):
  for x in range(256):
   var p:=Vector2(-128.+x*.5,-128.+z*.5)
   var is_core:bool=protected_core(protected,p)
   var want:bool=closed(target,p) and not is_core
   var actual:bool=not terrain.data.get_control_hole(Vector3(p.x,0.,p.y))
   if is_core and actual:protected_core_visible+=1
   if want:expected_count+=1
   if want and actual:
    tp+=1
    var y:float=terrain.data.get_height(Vector3(p.x,0.,p.y))
    if not is_finite(y):return {"ok":false,"reason":"nonfinite actual target grid height"}
    min_h=minf(min_h,y);max_h=maxf(max_h,y);heights[Vector2i(x,z)]=y
    if closed(protected,p):
     underlay_min=minf(underlay_min,y);underlay_max=maxf(underlay_max,y)
     if protected_boundary(protected,p):
      underlay_boundary+=1
      if absf(y-tile.global_position.y)>1e-6:underlay_height_bad+=1
     else:
      underlay_inner+=1
      if absf(y-(tile.global_position.y-.002))>1e-6:underlay_height_bad+=1
     if y>=source_visual_floor:underlay_height_bad+=1
    else:
     exterior_points+=1;exterior_min=minf(exterior_min,y);exterior_max=maxf(exterior_max,y)

    var local:Vector2=p+Vector2(200.,125.)
    var road:bool=closed(Rect2(5.,120.,390.,6.),local) or closed(Rect2(135.,60.,5.,60.),local) or closed(Rect2(340.,55.,6.,65.),local)
    var base_id:int=terrain.data.get_control_base_id(Vector3(p.x,0.,p.y))
    if road:
     road_points+=1
     if base_id!=2:road_id_bad+=1
     if absf(y-tile.global_position.y)>1e-6:road_height_bad+=1
    else:
     nonroad_points+=1
     if base_id!=1:nonroad_id_bad+=1
    var edge:float=minf(minf(p.x-target.position.x,target.end.x-p.x),minf(p.y-target.position.y,target.end.y-p.y))
    if edge<=.5:edges.append(y)
   elif actual:fp+=1
   elif want:fn+=1
 for k:Vector2i in heights:
  for offset:Vector2i in [Vector2i.RIGHT,Vector2i.DOWN]:
   if heights.has(k+offset):slopes.append(rad_to_deg(atan(absf(float(heights[k+offset])-float(heights[k]))/.5)))
 for z in range(255):
  for x in range(255):
   var p:=Vector2(-128.+x*.5,-128.+z*.5);var q:=p+Vector2(.5,.5)
   if not closed(target,p) or not closed(target,q):continue
   if not (q.x<=protected.position.x or p.x>=protected.end.x or q.y<=protected.position.y or p.y>=protected.end.y):continue
   exterior_cells+=1
   if not (heights.has(Vector2i(x,z)) and heights.has(Vector2i(x+1,z)) and heights.has(Vector2i(x,z+1)) and heights.has(Vector2i(x+1,z+1))):exterior_missing_cells+=1
 if exterior_cells!=int(binding.expected_exterior_full_cells) or exterior_missing_cells!=0 or exterior_points!=3745 or underlay_boundary!=250 or underlay_inner!=242 or protected_core_visible!=0 or underlay_height_bad!=0:return {"ok":false,"reason":"exact continuous exterior cell / protected source underlap grid contract","exterior_cells":exterior_cells,"missing_cells":exterior_missing_cells,"exterior_points":exterior_points,"boundary":underlay_boundary,"inner":underlay_inner,"core_visible":protected_core_visible,"height_bad":underlay_height_bad}
 if expected_count==0 or tp!=4237 or fp>0 or fn>0 or road_points!=143 or nonroad_points==0 or road_id_bad!=0 or road_height_bad!=0 or nonroad_id_bad!=0:return {"ok":false,"reason":"candidate footprint outside target/protected A57 or empty","true_positive":tp,"false_positive":fp,"false_negative":fn}
 if float(binding.actual_source_relief_strength)!=0. or absf(exterior_min-tile.global_position.y)>1e-6 or absf(exterior_max-tile.global_position.y)>1e-6:return {"ok":false,"reason":"candidate changed actual zero-relief exterior source plane","min":exterior_min,"max":exterior_max}
 slopes.sort();edges.sort()
 var metrics:Dictionary={"expected_grid_points":expected_count,"exterior_grid_points":exterior_points,"protected_boundary_underlay_vertices":underlay_boundary,"protected_inner_underlay_vertices":underlay_inner,"protected_core_visible_vertices":protected_core_visible,"underlay_height_mismatches":underlay_height_bad,"outer_full_cells":exterior_cells,"outer_cells_missing_corners":exterior_missing_cells,"exterior_height_min_m":exterior_min,"exterior_height_max_m":exterior_max,"underlay_height_min_m":underlay_min,"underlay_height_max_m":underlay_max,"a57_visual_y_min":source_visual_floor,"a57_base_mesh_y_min":actual_a57.position.y,"min_visual_clearance_m":source_visual_floor-underlay_max,"visible_road_control_points":road_points,"road_control_id_mismatches":road_id_bad,"road_base_height_mismatches":road_height_bad,"visible_nonroad_control_points":nonroad_points,"nonroad_control_id_mismatches":nonroad_id_bad,"true_positive":tp,"false_positive":fp,"false_negative":fn,"native_control_mask_iou":float(tp)/float(tp+fp+fn),"height_min_m":min_h,"height_max_m":max_h,"outer_edge_height_range_m":[edges.front(),edges.back()] if not edges.is_empty() else [],"grid_slope_max_deg":slopes.back() if not slopes.is_empty() else null,"grid_slope_p95_deg":slopes[mini(slopes.size()-1,ceili(slopes.size()*.95)-1)] if not slopes.is_empty() else null,"height_not_original_shader_displacement_equivalence":true,"rendered_hole_edge_requires_native_pixel_review":true}
 return {"ok":true,"regions":4,"texture_count":3,"collision_disabled":terrain.collision_mode==0,"protected_a57_core_control_holes":true,"protected_a57_visual_underlap_only":true,"candidate_not_equivalent":true,"staged_render_layers":terrain.render_layers&1048575,"source_cast_shadow":tile.cast_shadow,"color_mode":binding.get("color_mode","r1-no-colormap"),"metrics":metrics,"height_sha256":FileAccess.get_sha256(root+"height.rf.bin"),"control_sha256":FileAccess.get_sha256(root+"control.rf.bin")}

# Keep exact generated built-in material at dry. Only uniform wet response,
# no sampler changes, no new textures or physical height changes. Runtime
# reads canonical hidden source material wetness after existing A55 update.
func prepare_live_wetness()->Dictionary:
 if not is_instance_valid(terrain) or not is_instance_valid(source_tile):return {"ok":false,"reason":"terrain or source unavailable"}
 var m:Variant=terrain.material
 m.set_shader_override_enabled(true)
 var sh:Shader=m.get_shader_override()
 if sh==null:return {"ok":false,"reason":"upstream exact shader template unavailable"}
 var code:String=sh.code
 var albedo:String="ALBEDO = mat.albedo_height.rgb * color_map.rgb;"
 var rough:String="ROUGHNESS = roughness;"
 var spec:String="SPECULAR = specular;"
 if code.count("shader_type spatial;")!=1 or code.count(albedo)!=1 or code.count(rough)!=1 or code.count(spec)!=1:return {"ok":false,"reason":"exact generated upstream output anchors differ"}
 generated_shader_sha=code.sha256_text()
 var patched:String=code.replace("shader_type spatial;","shader_type spatial;\nuniform float a151_live_wetness=0.0;")
 patched=patched.replace(albedo,"ALBEDO = mat.albedo_height.rgb * color_map.rgb * mix(1.0,.72,a151_live_wetness);")
 patched=patched.replace(rough,"ROUGHNESS = mix(roughness,max(.33,roughness*.54),a151_live_wetness);")
 patched=patched.replace(spec,"SPECULAR = mix(specular,.28,a151_live_wetness);")
 wet_shader=Shader.new();wet_shader.code=patched
 var declared:=false
 for u in wet_shader.get_shader_uniform_list():
  if u.name=="a151_live_wetness":declared=true
 if not declared:return {"ok":false,"reason":"live wetness shader failed native compile"}
 m.set_shader_override(wet_shader)
 m.set_shader_param("blend_sharpness",.12);m.set_shader_param("a151_live_wetness",0.0)
 var w:Variant=m.get_shader_param("a151_live_wetness");var blend:Variant=m.get_shader_param("blend_sharpness")
 if not w is float or not blend is float or not is_equal_approx(float(w),0.) or not is_equal_approx(float(blend),.12):return {"ok":false,"reason":"native shader override parameter retention unavailable","actual_wetness":w,"actual_blend":blend}
 return {"ok":true,"generated_sha256":generated_shader_sha,"wet_shader_sha256":patched.sha256_text(),"dry_identity_formula":true,"extra_samplers":0}
func apply_source_wetness(cam:Camera3D)->bool:
 if not is_instance_valid(terrain) or not is_instance_valid(source_tile) or not is_instance_valid(cam):return false
 var mat:=source_tile.get_active_material(0) as ShaderMaterial
 if mat==null or mat.shader.code.sha256_text()!="f4e3780f22b81b6ebdc594d93af21d516f31a2150539bb278f26611297ddbcc7":return false
 var relief:Variant=mat.get_shader_parameter("relief_strength");var contact:Variant=mat.get_shader_parameter("contact_strength")
 if not relief is float or not contact is float or not is_equal_approx(float(relief),0.) or not is_equal_approx(float(contact),0.):return false
 # Clip/global displacement owner can be activated by LOD/quality changes;
 # restore exact original on any mismatch instead of overlapping terrain.
 if mat.get_shader_parameter("global_clip")==true or mat.get_shader_parameter("global_micro")==true or mat.get_shader_parameter("global_clay")==true or mat.get_shader_parameter("hydro_trial")!=true or mat.get_shader_parameter("lawn_enabled125")!=true:return false
 if active and source_tile.is_visible_in_tree():return false
 var raw:Variant=mat.get_shader_parameter("wetness")
 if not raw is float or not is_finite(raw) or raw<0. or raw>1.:return false
 if terrain.get_camera()!=cam:terrain.set_camera(cam)
 if not is_equal_approx(live_wetness,float(raw)):
  terrain.material.set_shader_param("a151_live_wetness",float(raw));live_wetness=float(raw)
 var actual:Variant=terrain.material.get_shader_param("a151_live_wetness")
 return actual is float and is_equal_approx(float(actual),float(raw))
func commit_visible()->bool:
 if not is_instance_valid(terrain) or not is_instance_valid(source_tile) or not source_tile.is_visible_in_tree() or terrain.collision_mode!=0:return false
 terrain.render_layers=source_tile.layers|(1<<31)
 if (terrain.render_layers&1048575)!=(source_tile.layers&1048575):return false
 source_tile.hide();active=true
 return not source_tile.is_visible_in_tree()
func show_source()->void:
 if is_instance_valid(source_tile):source_tile.show()
 if is_instance_valid(terrain):terrain.render_layers=(1<<31)
 active=false
func resume_candidate()->bool:return commit_visible()
func _exit_tree()->void:
 if active and is_instance_valid(source_tile):source_tile.show()

