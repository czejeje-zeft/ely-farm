extends SceneTree
func _initialize():
 var candidate:bool="--candidate" in OS.get_cmdline_user_args()
 var prefix:String="dilated-" if candidate else "alpha-"
 var t:=load("res://assets/"+("island_tree_02-leaves-edge128-alphaexact.png" if candidate else "a26-shared-9b80d530ea9c61a6c946-alpha.png")) as Texture2D
 var i:=t.get_image()
 var orig:Dictionary={"format":i.get_format(),"width":i.get_width(),"height":i.get_height(),"mipmap_count":i.get_mipmap_count(),"bytes":i.get_data_size()}
 if i.is_compressed():assert(i.decompress()==OK)
 var out:Array=[]
 for m in range(i.get_mipmap_count()+1):
  var w:=maxi(1,i.get_width()>>m)
  var h:=maxi(1,i.get_height()>>m)
  var start:=i.get_mipmap_offset(m)
  var end:=i.get_mipmap_offset(m+1) if m<i.get_mipmap_count() else i.get_data_size()
  var level:=Image.create_from_data(w,h,false,i.get_format(),i.get_data().slice(start,end))
  assert(level.save_png("res://out/"+prefix+"mip-%02d.png"%m)==OK)
  out.append([m,w,h,start,end])
 var f:=FileAccess.open("res://out/"+prefix+"mip-receipt.json",FileAccess.WRITE)
 f.store_string(JSON.stringify({"native":orig,"decompressed_format":i.get_format(),"levels":out},"  "));f.close()
 print("EXACT_NATIVE_ALPHA_MIPS ",out)
 quit()
