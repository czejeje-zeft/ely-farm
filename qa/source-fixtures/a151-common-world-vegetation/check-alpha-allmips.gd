extends SceneTree
func _initialize():
 var receipt:Array=[]
 for i in range(4):
  for fmt in ["s3tc","etc2"]:
   var a:Image
   var b:Image
   for kind in ["old","albedo"]:
    var cfg:=ConfigFile.new()
    assert(cfg.load("res://%s-%d.png.import"%[kind,i])==OK)
    var t:=load(cfg.get_value("remap","path."+fmt)) as Texture2D
    var im:=t.get_image()
    assert(im and im.get_width()==1024 and im.get_mipmap_count()==10 and im.is_compressed())
    assert(im.decompress()==OK);im.convert(Image.FORMAT_RGBA8)
    if kind=="old":a=im
    else:b=im
   var bytes0:=a.get_data()
   var bytes1:=b.get_data()
   assert(bytes0.size()==bytes1.size())
   var levels:Array=[]
   for m in range(11):
    var size:int=1024>>m
    var offset:int=a.get_mipmap_offset(m)
    assert(offset==b.get_mipmap_offset(m))
    var delta:int=0
    for pix in range(size*size):
     if bytes0[offset+pix*4+3]!=bytes1[offset+pix*4+3]:delta+=1
    assert(delta==0,"alpha changed at mip "+str(m))
    levels.append({"mip":m,"size":size,"delta":delta})
   receipt.append({"view":i,"format":fmt,"alpha_exact_all_mips":true,"levels":levels})
 var f:=FileAccess.open("res://alpha-allmips-receipt.json",FileAccess.WRITE)
 f.store_string(JSON.stringify(receipt,"  "))
 print("CARD_IMPORTED_ALPHA_EXACT_ALL_MIPS_PASS ",receipt.size())
 quit()
