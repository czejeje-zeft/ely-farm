extends Node3D
## Native Terrain3D 1.1.0 only. Loaded dynamically for candidate mode, not source-only.
var terrain:Terrain3D
func closed(r:Rect2,xz:Vector2)->bool:
 return xz.x>=r.position.x and xz.x<=r.end.x and xz.y>=r.position.y and xz.y<=r.end.y
func install(cam:Camera3D,tile:MeshInstance3D,binding:Dictionary,target:Rect2,protected:Rect2)->Dictionary:
 var root:String="res://a139-world-pilot/"
 var required:Array[String]=["height.rf","control.rf","grass-albedo-height.png","earth-albedo-height.png","road-albedo-height.png","grass-normal-roughness.png","earth-normal-roughness.png","road-normal-roughness.png"]
 var r2:bool=binding.variant=="r2"
 if r2:
  if binding.get("color_mode") not in ["source-dry","fixed-wet-witness"]:return {"ok":false,"reason":"explicit R2 color witness mode required"}
  required.append("color-dry.rgba" if binding.color_mode=="source-dry" else "color-wet.rgba")
 if binding.outputs.size()!=required.size():return {"ok":false,"reason":"exact candidate output count mismatch"}
 for rel in required:
  if not binding.outputs.has("a139-world-pilot/"+rel):return {"ok":false,"reason":"candidate output missing "+rel}
 if not global_transform.is_equal_approx(Transform3D.IDENTITY):return {"ok":false,"reason":"candidate coordinate origin not identity"}
 terrain=Terrain3D.new();terrain.name="A139MappedCourtyardTerrainVisual_ONLY"
 terrain.free_editor_textures=false
 add_child(terrain);terrain.set_camera(cam);terrain.region_size=128;terrain.vertex_spacing=.5;terrain.collision_mode=0
 terrain.ocean_enabled=false
 terrain.set("cast_shadows",int(tile.cast_shadow))
 # Terrain3D reserves the mouse layer 32; runtime camera sees exact source 1-20 layers.
 terrain.render_layers=tile.layers|(1<<31)
 if (terrain.render_layers&1048575)!=(tile.layers&1048575) or int(terrain.cast_shadows)!=int(tile.cast_shadow) or terrain.collision_mode!=0:return {"ok":false,"reason":"visual layer/shadow/collider policy mismatch"}
 terrain.material.world_background=0;terrain.material.auto_shader_enabled=false;terrain.material.show_checkered=false
 var textures:Array[Terrain3DTextureAsset]=[]
 var specs:Array=[["grass",.7142857],["earth",1./2.3],["road",.5]]
 for i in range(specs.size()):
  var a:=Terrain3DTextureAsset.new();a.id=i;a.name=str(specs[i][0]);a.uv_scale=float(specs[i][1]);a.detiling_rotation=0.;a.detiling_shift=0.;a.normal_depth=.9
  var al:Image=Image.load_from_file(root+a.name+"-albedo-height.png")
  var nr:Image=Image.load_from_file(root+a.name+"-normal-roughness.png")
  if not al or not nr or al.get_size()!=Vector2i(2048,2048) or nr.get_size()!=al.get_size():return {"ok":false,"reason":"candidate material map dimensions"}
  al.convert(Image.FORMAT_RGBA8);nr.convert(Image.FORMAT_RGBA8)
  if al.generate_mipmaps()!=OK or nr.generate_mipmaps()!=OK:return {"ok":false,"reason":"candidate mip generation"}
  a.albedo_texture=ImageTexture.create_from_image(al);a.normal_texture=ImageTexture.create_from_image(nr);textures.append(a)
 terrain.assets.set_texture_list(textures)
 var hbytes:PackedByteArray=FileAccess.get_file_as_bytes(root+"height.rf")
 var cbytes:PackedByteArray=FileAccess.get_file_as_bytes(root+"control.rf")
 if hbytes.size()!=256*256*4 or cbytes.size()!=hbytes.size():return {"ok":false,"reason":"exact grid byte count"}
 var height:Image=Image.create_from_data(256,256,false,Image.FORMAT_RF,hbytes)
 var control:Image=Image.create_from_data(256,256,false,Image.FORMAT_RF,cbytes)
 var color:Image=null
 if r2:
  var colbytes:PackedByteArray=FileAccess.get_file_as_bytes(root+str(required.back()))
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
 var tp:int=0;var fp:int=0;var fn:int=0;var road_points:int=0;var road_id_bad:int=0;var road_height_bad:int=0;var nonroad_points:int=0;var nonroad_id_bad:int=0;var min_h:float=INF;var max_h:float=-INF
 var slopes:Array[float]=[];var edges:Array[float]=[];var expected_count:int=0
 var heights:Dictionary={}
 for z in range(256):
  for x in range(256):
   var p:=Vector2(-128.+x*.5,-128.+z*.5)
   var want:bool=closed(target,p) and not closed(protected,p)
   var actual:bool=not terrain.data.get_control_hole(Vector3(p.x,0.,p.y))
   if want:expected_count+=1
   if want and actual:
    tp+=1
    var y:float=terrain.data.get_height(Vector3(p.x,0.,p.y))
    if not is_finite(y):return {"ok":false,"reason":"nonfinite actual target grid height"}
    min_h=minf(min_h,y);max_h=maxf(max_h,y);heights[Vector2i(x,z)]=y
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
 if expected_count==0 or tp==0 or fp>0 or fn>0 or road_points==0 or nonroad_points==0 or road_id_bad!=0 or road_height_bad!=0 or nonroad_id_bad!=0:return {"ok":false,"reason":"candidate footprint outside target/protected A57 or empty","true_positive":tp,"false_positive":fp,"false_negative":fn}
 if float(binding.actual_source_relief_strength)==0. and (absf(min_h-tile.global_position.y)>1e-6 or absf(max_h-tile.global_position.y)>1e-6):return {"ok":false,"reason":"candidate changed actual zero-relief source plane","min":min_h,"max":max_h}
 slopes.sort();edges.sort()
 var metrics:Dictionary={"expected_grid_points":expected_count,"visible_road_control_points":road_points,"road_control_id_mismatches":road_id_bad,"road_base_height_mismatches":road_height_bad,"visible_nonroad_control_points":nonroad_points,"nonroad_control_id_mismatches":nonroad_id_bad,"true_positive":tp,"false_positive":fp,"false_negative":fn,"native_control_mask_iou":float(tp)/float(tp+fp+fn),"height_min_m":min_h,"height_max_m":max_h,"outer_edge_height_range_m":[edges.front(),edges.back()] if not edges.is_empty() else [],"grid_slope_max_deg":slopes.back() if not slopes.is_empty() else null,"grid_slope_p95_deg":slopes[mini(slopes.size()-1,ceili(slopes.size()*.95)-1)] if not slopes.is_empty() else null,"height_not_original_shader_displacement_equivalence":true,"rendered_hole_edge_requires_native_pixel_review":true}
 return {"ok":true,"regions":4,"texture_count":3,"collision_disabled":terrain.collision_mode==0,"protected_a57_control_holes":true,"candidate_not_equivalent":true,"effective_render_layers":terrain.render_layers&1048575,"source_cast_shadow":tile.cast_shadow,"color_mode":binding.get("color_mode","r1-no-colormap"),"metrics":metrics,"height_sha256":FileAccess.get_sha256(root+"height.rf"),"control_sha256":FileAccess.get_sha256(root+"control.rf")}
