extends SceneTree
# Offline developer asset conversion; no application runtime dependency.
func _initialize()->void:
 var args:=OS.get_cmdline_user_args()
 if args.is_empty():quit(1);return
 var path:String=args[0]
 for name in DirAccess.get_files_at(path):
  if not name.ends_with(".ktx2"):continue
  var p:=path.path_join(name);var im:=Image.new();var e:=im.load_ktx_from_buffer(FileAccess.get_file_as_bytes(p))
  if e!=OK:push_error("KTX decode failed "+name);quit(2);return
  if im.is_compressed() and im.decompress()!=OK:push_error("Texture decompress failed "+name);quit(3);return
  if im.save_png(p.get_basename()+".png")!=OK:quit(4);return
  print("CROP_TEXTURE_DECODE ",name," ",im.get_size())
 quit()
