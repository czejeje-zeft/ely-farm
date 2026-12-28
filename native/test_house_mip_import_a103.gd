extends SceneTree
## Run only AFTER clean import, narrow staging policy, second Godot import.
## Fails unless engine's actual imported pixels AND full mip chain are
## equivalent to the exact A103 reviewed Image.generate_mipmaps candidate.
const PREFIX="res://assets/generated/house-a15/materials/"
const MAPS=["white_plaster_02/clean-plaster.jpg","white_plaster_02/nor_gl.jpg","white_plaster_02/rough.jpg","wood_floor/diffuse.jpg","wood_floor/nor_gl.jpg","wood_floor/rough.jpg","wood_floor/ao.jpg","marble_01/diffuse.jpg","marble_01/nor_gl.jpg","marble_01/rough.jpg","marble_01/ao.jpg"]
func _initialize()->void:
 var rows:Array=[]
 for name in MAPS:
  var path:String=PREFIX+name;var texture:=load(path) as Texture2D
  if not texture:push_error("A103 missing actual imported texture "+path);quit(2);return
  var imported:=texture.get_image();var source:=Image.load_from_file(path)
  if not imported or imported.is_empty() or not source or source.is_empty():push_error("A103 actual decoded source unavailable "+path);quit(3);return
  if imported.is_compressed():
   if imported.decompress()!=OK:push_error("A103 imported decode fail "+path);quit(4);return
  if source.is_compressed():
   if source.decompress()!=OK:push_error("A103 source decode fail "+path);quit(5);return
  var source_bytes:=source.get_data();var actual_bytes:=imported.get_data()
  if not imported.has_mipmaps() or imported.get_size()!=source.get_size() or imported.get_format()!=source.get_format() or actual_bytes.slice(0,source_bytes.size())!=source_bytes:
   push_error("A103 import not equivalent to original mip0/dimensions/format "+path);quit(6);return
  var normal:bool=name.ends_with("/nor_gl.jpg")
  if source.generate_mipmaps(normal)!=OK:push_error("A103 expected mip generation fail "+path);quit(7);return
  if imported.get_mipmap_count()!=source.get_mipmap_count() or actual_bytes!=source.get_data():
   push_error("A103 actual imported mip chain differs from reviewed A103 candidate "+path);quit(8);return
  rows.append({"path":path,"dimensions":str(imported.get_size()),"levels":imported.get_mipmap_count(),"normal_renormalized":normal,"mip0_and_all_lower_levels_exact":true})
 print("A103_ACTUAL_IMPORT_PARITY_PASS ",rows.size()," ",JSON.stringify(rows));quit(0)
