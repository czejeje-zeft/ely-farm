extends SceneTree
func _initialize():
 var report:Dictionary={}
 for i in range(4):
  for kind in ["rg","rough","weights"]:
   var bytes:=FileAccess.get_file_as_bytes("res://explicit-%s-%d.bin"%[kind,i])
   var original:=Image.create_from_data(1024,1024,true,Image.FORMAT_R8 if kind=="rough" else Image.FORMAT_RG8,bytes)
   assert(original.get_data()==bytes)
   assert(original.get_mipmap_count()==10)
   var name:String="explicit-%s-%d-lossless"%[kind,i]
   var dst:String="res://"+name+".res"
   assert(ResourceSaver.save(original,dst)==OK)
   var recovered:=ResourceLoader.load(dst,"Image",ResourceLoader.CACHE_MODE_IGNORE) as Image
   assert(recovered and recovered.get_data()==bytes and recovered.get_format()==original.get_format())
   var texture:=ImageTexture.create_from_image(recovered)
   var witness:=texture.get_image()
   assert(witness and witness.get_data()==bytes and witness.get_format()==original.get_format())
   report[name]={"format":original.get_format(),"payload_bytes":bytes.size(),"serialized_bytes":FileAccess.get_file_as_bytes(dst).size(),"mips":original.get_mipmap_count(),"reload_exact":true,"image_texture_roundtrip_exact_headless":true}
   recovered.convert(Image.FORMAT_RGBA8)
   for m in [0,1,2,3]:
    var offs:int=recovered.get_mipmap_offset(m)
    var sz:int=1024>>m
    var level:=Image.create_from_data(sz,sz,false,Image.FORMAT_RGBA8,recovered.get_data().slice(offs,offs+sz*sz*4))
    assert(level.save_png("res://"+name+".m%d.decoded"%m)==OK)
 var f:=FileAccess.open("res://explicit-lossless-recovery-payload-receipt.json",FileAccess.WRITE)
 f.store_string(JSON.stringify(report,"  "))
 print("EXPLICIT_LOSSLESS_NATIVE_IMAGE_PAYLOAD_PASS ",report.size())
 quit()
