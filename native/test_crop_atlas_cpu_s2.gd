extends SceneTree
const Atlas=preload("res://crop_atlas_cpu_s2.gd")
const PATH="res://assets/generated/crop-a44-native/young-corn-row-lod0_corn_young_color.png"
const SHA="08ddfc17ec0ff0a05bf613ad2a7a1e2b6d61841716bfec9720f996d8739dfd38"
func require(ok:bool,what:String)->bool:
 if ok:return true
 push_error("CROP_ATLAS_CPU_QA_FAIL "+what);quit(2);return false
func oracle(img:Image)->Dictionary:
 assert(img and not img.is_empty() and not img.is_compressed())
 var rgb:=Vector3.ZERO;var n:int=0;var opaque:int=0
 for y in range(0,img.get_height(),8):
  for x in range(0,img.get_width(),8):
   var p:=img.get_pixel(x,y)
   if p.a>.8:
    opaque+=1
    if p.g>p.r*1.12 and p.g>p.b*1.2:n+=1;rgb+=Vector3(p.r,p.g,p.b)
 assert(n>0)
 return {"sample":rgb/float(n),"count":n,"opaque":opaque}
func corr(result:Dictionary,decoded:Image,base:Dictionary,original:Vector2i)->bool:
 if not require(result.ok,"checked decode result "+str(result)):return false
 var o:=oracle(decoded)
 var a:Color=result.color;var v:=Vector3(a.r,a.g,a.b)
 var raw:Vector3=base.sample
 # Exact algorithm on same decoded pixels; lossy compressed variants need
 # calibrated tolerance relative to original source, not byte equality.
 return require(result.dimensions==original and result.count==o.count and result.opaque==o.opaque and v.distance_to(o.sample)<.00001,"decoder sample parity") and require(absf(float(o.count)/float(base.count)-1.)<.25 and absf(float(o.opaque)/float(base.opaque)-1.)<.12 and v.distance_to(raw)<.075,"source green/alpha proportions preserved")
func _initialize()->void:
 if not require(FileAccess.get_sha256(PATH)==SHA,"actual source SHA"):return
 var raw:=Image.new()
 if not require(raw.load_png_from_buffer(FileAccess.get_file_as_bytes(PATH))==OK and raw.get_size()==Vector2i(1024,1152),"actual source PNG"):return
 var base:=oracle(raw);var original:=Atlas.sample_image(raw)
 if not require(base.count==4255 and original.ok and original.count==base.count and not original.source_compressed,"exact source count"):return
 if not require(base.sample.distance_to(Vector3(.10278196355,.22070367042,.03386373586))<.00002,"exact original atlas RGB"):return
 var rows:Array=[]
 for setting in [[Image.COMPRESS_S3TC,Image.FORMAT_DXT5,"BC3"],[Image.COMPRESS_ETC2,Image.FORMAT_ETC2_RGBA8,"ETC2_RGBA8"]]:
  var encoded:=raw.duplicate() as Image
  var rc:int=encoded.compress_from_channels(setting[0],Image.USED_CHANNELS_RGBA)
  if not require(rc==OK and encoded.is_compressed() and int(encoded.get_format())==int(setting[1]),"exact editor compression "+str(setting[2])+" err="+str(rc)+" fmt="+str(encoded.get_format())):return
  var encoded_bytes:=encoded.get_data();var decoded:=encoded.duplicate() as Image
  if not require(decoded.decompress()==OK and not decoded.is_compressed(),"oracle decoder "+str(setting[2])):return
  var result:=Atlas.sample_image(encoded)
  if not corr(result,decoded,base,raw.get_size()):return
  if not require(encoded.is_compressed() and encoded.get_data()==encoded_bytes,"unchanged input compressed image/alpha"):return
  rows.append({"format":setting[2],"count":result.count,"opaque":result.opaque,"color":str(result.color),"cpu_format":result.cpu_format,"source_unchanged":true})
 var texture:=load(PATH) as Texture2D
 if not require(texture!=null,"actual imported atlas"):return
 var imported:=texture.get_image();var prior_bytes:=imported.get_data();var imported_compressed:=imported.is_compressed()
 if "--require-imported-compressed" in OS.get_cmdline_user_args():
  if not require(imported_compressed,"actual lean import must be VRAM-compressed"):return
 var imported_decoded:=imported.duplicate() as Image
 if imported_decoded.is_compressed():
  if not require(imported_decoded.decompress()==OK and not imported_decoded.is_compressed(),"actual imported decoder"):return
 var result:=Atlas.sample_texture(texture)
 if not corr(result,imported_decoded,base,raw.get_size()):return
 var again:=texture.get_image()
 if not require(again.get_data()==prior_bytes and again.is_compressed()==imported_compressed and again.get_size()==raw.get_size(),"imported GPU texture not mutated"):return
 if not require(not Atlas.sample_image(Image.new()).ok,"empty decode rejected"):return
 print("CROP_ATLAS_CPU_ACTUAL_COMPRESSED_PASS ",JSON.stringify({"source_count":base.count,"source_opaque":base.opaque,"source_rgb":str(base.sample),"formats":rows,"actual_imported_format":int(again.get_format()),"actual_imported_compressed":imported_compressed,"actual_count":result.count,"actual_opaque":result.opaque,"actual_rgb":str(result.color),"gpu_source_unchanged":true}));quit(0)
