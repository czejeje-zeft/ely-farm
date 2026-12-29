extends SceneTree
func _initialize()->void:
 var path:="res://assets/landscape-a125/lawn_a125_normal_rough_ao.bin"
 assert(FileAccess.file_exists(path))
 var data:=FileAccess.get_file_as_bytes(path)
 var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(data)
 assert(data.size()==3457658 and h.finish().hex_encode()=="4617709e1d09f6cb11ca6b33b13d2d1680004a588cd66d2cd4f5d1bf1c6a9f58")
 var i:=Image.new();assert(i.load_png_from_buffer(data)==OK and i.get_format()==Image.FORMAT_RGBA8 and i.get_size()==Vector2i(1024,1024));assert(i.generate_mipmaps()==OK)
 var t:=ImageTexture.create_from_image(i);assert(t.get_width()==1024 and t.get_height()==1024)
 print("A125_RAW_LAWN_BIN_EXACT_PASS")
 quit(0)
