extends SceneTree
const A=preload("res://farm_import_attestation_s14.gd")
const RECEIPT="res://assets/farm-import-attestation/combine-exact-a136.json"
func _initialize()->void:
 var r:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(RECEIPT));var maps:Dictionary={}
 for row in r.material_textures:
  for role in row.tex:
   var v:Dictionary=row.tex[role]
   if v.is_empty() or maps.has(v.path):continue
   maps[v.path]=v
 assert(maps.size()==5 and r.source_texture_sha.size()==5)
 for p in r.source_texture_sha:assert(maps.has(p) and FileAccess.get_sha256(p)==r.source_texture_sha[p])
 var data:Dictionary={}
 for fmt in ["s3tc","etc2"]:
  var rows:Dictionary={}
  for path in maps:
   var cfg:=ConfigFile.new();assert(cfg.load(path+".import")==OK)
   var payload:String=cfg.get_value("remap","path."+fmt)
   var t:=load(payload) as Texture2D;assert(t)
   var im:=t.get_image();assert(im)
   if im.is_compressed():assert(im.decompress()==OK)
   im.convert(Image.FORMAT_RGBA8);im.clear_mipmaps()
   rows[path]={"path":path,"width":im.get_width(),"height":im.get_height(),"rgba":A.hash_data(im.get_data()),"payload":payload,"payload_sha":FileAccess.get_sha256(payload)}
   assert(rows[path].width==maps[path].width and rows[path].height==maps[path].height)
   if fmt=="s3tc":assert(rows[path].rgba==maps[path].rgba)
  data[fmt]=rows
 var f:=FileAccess.open("res://assets/farm-import-attestation/combine-exact-a136-platforms.json",FileAccess.WRITE);f.store_string(JSON.stringify(data,"\t"));f.close()
 print("A136_PLATFORM_SOURCE_TEXTURES_PASS ",data.size()," ",maps.size());quit(0)
