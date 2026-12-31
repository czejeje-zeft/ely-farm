extends SceneTree
func _initialize()->void:
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://island02-payload-manifest.json"))
 assert(FileAccess.get_sha256("res://island02-payload-manifest.json")=="563ecf46d73fad1512ca7c6ff6c21c5e513f3706d7fdce6eb432b0050d30d3dd")
 var reports:Array=[]
 for script_path in ["res://family_visible_view_registry.gd"]:
  var reg:RefCounted=load(script_path).new()
  # Source registry acquisition only, no policy or world acceptance asserted.
  reg.payload_manifests={"island_tree_02":manifest}
  reg.budget=2*8388633
  var keys:Array=[]
  var image_rows:Array=[]
  for view in range(4):
   var old:=ResourceLoader.load("res://assets/generated/tree-a26/island_tree_02-card-%d.png"%view,"Texture2D",ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
   var candidate:=ResourceLoader.load("res://assets/generated/tree-a26-family-qa/island_tree_02/reflectance-%d.png"%view,"Texture2D",ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
   var before:Array=[]
   for texture in [old,candidate]:
    var im:Image=texture.get_image()
    assert(im.is_compressed() and im.get_data_size()==1398128)
    before.append({"format":im.get_format(),"size":im.get_data_size(),"bytes_sha":hash_bytes(im.get_data())})
   assert(reg.native_alpha_equal(old,candidate))
   var after:Array=[]
   for texture in [old,candidate]:
    var im:Image=texture.get_image()
    after.append({"format":im.get_format(),"size":im.get_data_size(),"bytes_sha":hash_bytes(im.get_data())})
   assert(before==after,"Readback must not mutate original compressed texture")
   image_rows.append({"view":view,"before":before,"after":after,"exact":true})
   var key:String=reg.acquire("island_tree_02",view)
   assert(not key.is_empty())
   assert(reg.acquire("island_tree_02",view)==key)
   assert(reg.cache[key].refs==2 and reg.payload_resident==8388633*(keys.size()+1))
   reg.release(key)
   keys.append(key)
   if keys.size()==2:
    reg.release(keys.pop_front())
  for key in keys:reg.release(key)
  assert(reg.cache.is_empty() and reg.payload_resident==0 and reg.peak_payload==2*8388633)
  reports.append({"script":script_path,"sha256":FileAccess.get_sha256(script_path),"views":4,"alpha_copy_nonmutation":image_rows,"shared_ref_acquisition":true,"atomic_two_view_peak_bytes":reg.peak_payload,"release_exact":true})
 var f:=FileAccess.open("res://acquire-fixture-receipt.json",FileAccess.WRITE)
 f.store_string(JSON.stringify(reports,"  "))
 print("ISLAND02_REGISTRY_ACQUIRE_NATIVE_PASS ",reports.size()," corrected, all 4 source views")
 quit()

func hash_bytes(b:PackedByteArray)->String:
 var ctx:=HashingContext.new()
 ctx.start(HashingContext.HASH_SHA256)
 ctx.update(b)
 return ctx.finish().hex_encode()
