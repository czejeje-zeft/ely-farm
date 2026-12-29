extends SceneTree
func _initialize()->void:
 var path:="res://assets/generated/ground-a59/arm-height.png"
 assert(FileAccess.get_sha256(path)=="ff150c0613bed6ec3671101e6c00fc13171f1636082c43c2aaeefdd37f142e2d")
 var t:=load(path) as Texture2D;assert(t and t.get_width()==2048 and t.get_height()==2081)
 var i:=t.get_image();assert(i and not i.is_empty())
 if i.is_compressed():assert(i.decompress()==OK)
 i.clear_mipmaps();assert(i.get_format()==Image.FORMAT_RGB8 and i.get_size()==Vector2i(2048,2081))
 var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(i.get_data())
 assert(h.finish().hex_encode()=="0d99f06e70b0f34f4fddd7b8b48950705cdd5d08af30b750e500dbe72488c37e")
 print("A131_EXACT_ARM_HEIGHT_NATIVE_IMPORT_PASS 2048x2081")
 quit(0)
