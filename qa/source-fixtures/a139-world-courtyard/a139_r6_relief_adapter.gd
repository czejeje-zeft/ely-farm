extends Node3D
const Grid=preload("res://a139_r6_relief_grid.gd")
var terrain:Terrain3D
var target_rows:Array=[]
var grid:Dictionary={}
func sha(b:PackedByteArray)->String:
 var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(b);return h.finish().hex_encode()
func install(cam:Camera3D,prior:Terrain3D,source:Dictionary,binding:Dictionary,contacts:Dictionary)->Dictionary:
 if not prior or not prior.is_visible_in_tree() or prior.vertex_spacing!=.5 or prior.collision_mode!=0 or prior.assets.get_texture_count()!=3 or prior.data.get_regions_active().size()!=4:return {"ok":false,"reason":"accepted R5 terrain not active"}
 var root:String="res://a139-world-pilot/"
 for rel in binding.outputs:
  if FileAccess.get_sha256("res://"+str(rel))!=binding.outputs[rel]:return {"ok":false,"reason":"exact R5 candidate file mismatch "+str(rel)}
 var scans:Array[Image]=[];var scan_receipts:Array=[]
 for label in ["grass_height","earth_height"]:
  var r:Dictionary=source.roles[label];var path:String="res://"+str(r.path)
  if r.kind!="raw_file" or FileAccess.get_sha256(path)!=r.raw_sha256:return {"ok":false,"reason":"exact actual scan source mismatch "+label}
  var im:Image=Image.load_from_file(path)
  if not im or im.is_empty():return {"ok":false,"reason":"actual scan decode "+label}
  scans.append(im);scan_receipts.append({"role":label,"path":r.path,"raw_sha256":r.raw_sha256,"decoded_size":[im.get_width(),im.get_height()]})
 var g:=Grid.new()
 var coarse_control:PackedByteArray=FileAccess.get_file_as_bytes(root+"control.rf");var coarse_color:PackedByteArray=FileAccess.get_file_as_bytes(root+"color-dry.rgba")
 grid=g.generate(coarse_control,coarse_color,scans[0],scans[1],Rect2(-92,-109,38,50),Rect2(-88,-107,31,31.5),contacts)
 if not grid.ok:return grid
 var h:Image=Image.create_from_data(Grid.WIDTH,Grid.DEPTH,false,Image.FORMAT_RF,grid.height)
 var c:Image=Image.create_from_data(Grid.WIDTH,Grid.DEPTH,false,Image.FORMAT_RF,grid.control)
 var co:Image=Image.create_from_data(Grid.WIDTH,Grid.DEPTH,false,Image.FORMAT_RGBA8,grid.color)
 terrain=Terrain3D.new();terrain.name="A139R6VisualOnlyExteriorRelief";terrain.free_editor_textures=false;add_child(terrain);terrain.set_camera(cam)
 terrain.region_size=128;terrain.vertex_spacing=Grid.SPACING;terrain.collision_mode=0;terrain.ocean_enabled=false
 terrain.render_layers=prior.render_layers;terrain.cast_shadows=prior.cast_shadows
 terrain.material.world_background=0;terrain.material.auto_shader_enabled=false;terrain.material.show_checkered=false
 var textures:Array[Terrain3DTextureAsset]=[];var specs:Array=[["grass",.7142857],["earth",1./2.3],["road",.5]]
 for i in range(3):
  var a:=Terrain3DTextureAsset.new();a.id=i;a.name=str(specs[i][0]);a.uv_scale=float(specs[i][1]);a.detiling_rotation=0.;a.detiling_shift=0.;a.normal_depth=.9
  var al:Image=Image.load_from_file(root+a.name+"-albedo-height.png");var nr:Image=Image.load_from_file(root+a.name+"-normal-roughness.png")
  if not al or not nr or al.get_size()!=Vector2i(2048,2048) or nr.get_size()!=al.get_size():return {"ok":false,"reason":"exact carried R5 map dimensions"}
  al.convert(Image.FORMAT_RGBA8);nr.convert(Image.FORMAT_RGBA8)
  if al.generate_mipmaps()!=OK or nr.generate_mipmaps()!=OK:return {"ok":false,"reason":"exact carried R5 texture mips"}
  a.albedo_texture=ImageTexture.create_from_image(al);a.normal_texture=ImageTexture.create_from_image(nr);textures.append(a)
 terrain.assets.set_texture_list(textures)
 var images:Array[Image]=[h,c,co];terrain.data.import_images(images,Vector3(Grid.ORIGIN.x,0,Grid.ORIGIN.y));await get_tree().process_frame
 terrain.material.set_shader_param("blend_sharpness",.12);terrain.material.macro_variation_enabled=false
 if terrain.vertex_spacing!=.25 or terrain.data.get_regions_active().size()!=6 or terrain.assets.get_texture_count()!=3 or terrain.collision_mode!=0 or not is_equal_approx(float(terrain.material.get_shader_param("blend_sharpness")),.12) or terrain.material.macro_variation_enabled:return {"ok":false,"reason":"native fine grid/material setup mismatch"}
 var max_error:float=0.;var mask_bad:int=0;var controls_bad:int=0;var visible:int=0;var max_contact_height:float=0.;var zero_bad:int=0
 var gh:PackedByteArray=grid.height;var gc:PackedByteArray=grid.control
 for iz in range(Grid.DEPTH):
  for ix in range(Grid.WIDTH):
   var i:int=(iz*Grid.WIDTH+ix)*4;var p:=Vector3(Grid.ORIGIN.x+ix*Grid.SPACING,0.,Grid.ORIGIN.y+iz*Grid.SPACING)
   var cv:int=gc.decode_u32(i);var want:bool=(cv&4)==0;var actual:bool=not terrain.data.get_control_hole(p)
   if actual!=want:mask_bad+=1
   if actual and want:
    visible+=1;var yy:float=terrain.data.get_height(p);var error:float=absf(yy-gh.decode_float(i));max_error=maxf(max_error,error)
    if terrain.data.get_control_base_id(p)!=((cv>>27)&31) or terrain.data.get_control_overlay_id(p)!=((cv>>22)&31):controls_bad+=1
    var p2:=Vector2(p.x,p.z)
    if not g.closed(Rect2(-88,-107,31,31.5),p2):
     if g.contact_mask(p2,contacts)==0.:
      max_contact_height=maxf(max_contact_height,absf(yy-Grid.BASE));if absf(yy-Grid.BASE)>1e-6:zero_bad+=1
     if ((cv>>27)&31)==2 and absf(yy-Grid.BASE)>1e-6:zero_bad+=1
 var ms:Dictionary=grid.metrics
 if visible!=16354 or ms.exterior!=14878 or ms.underlap!=1476 or ms.core!=14399 or ms.road!=525 or mask_bad!=0 or controls_bad!=0 or max_error>1e-6 or zero_bad!=0:return {"ok":false,"reason":"native grid/contact parity","metrics":ms,"mask_bad":mask_bad,"control_bad":controls_bad,"max_height_error":max_error,"zero_bad":zero_bad,"visible":visible}
 target_rows=grid.candidate_ground_targets
 return {"ok":true,"candidate_not_equivalent":true,"native_regions":6,"vertex_spacing_m":terrain.vertex_spacing,"collision_disabled":terrain.collision_mode==0,"texture_count":3,"exact_coarse_R5_control_color":true,"native_mask_mismatch":mask_bad,"native_control_id_mismatch":controls_bad,"native_height_error_m":max_error,"max_zero_contact_deviation_m":max_contact_height,"native_zero_constraint_mismatch":zero_bad,"source_scan_receipts":scan_receipts,"height_sha256":sha(gh),"control_sha256":sha(gc),"color_sha256":sha(grid.color),"grass_lowpass":grid.grass_lowpass,"earth_lowpass":grid.earth_lowpass,"metrics":ms,"raw_maps_unchanged":binding.outputs,"candidate_ground_targets":target_rows,"source_scan_mm_scale_is_artistic_not_surveyed":true}
