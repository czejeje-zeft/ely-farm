extends Node3D
const A=preload("res://terrain_a151_r5_native_adapter.gd")
func _ready()->void:
 var cam:=Camera3D.new();add_child(cam);cam.current=true;cam.position=Vector3(0,2,2)
 var a:=A.new();add_child(a);var t:Variant=ClassDB.instantiate("Terrain3D");a.terrain=t;t.free_editor_textures=false;a.add_child(t);t.set_camera(cam);t.region_size=128;t.vertex_spacing=.5;t.collision_mode=0
 t.material.world_background=0;t.material.auto_shader_enabled=false;t.material.show_checkered=false
 var textures:Array=Array([],TYPE_OBJECT,&"Terrain3DTextureAsset",null)
 for i in range(3):
  var tex:Variant=ClassDB.instantiate("Terrain3DTextureAsset");tex.id=i;tex.name="test-"+str(i)
  var im:=Image.create_empty(32,32,true,Image.FORMAT_RGBA8);im.fill(Color(.5,.5,.5,.5));im.generate_mipmaps();tex.albedo_texture=ImageTexture.create_from_image(im);tex.normal_texture=ImageTexture.create_from_image(im);textures.append(tex)
 t.assets.set_texture_list(textures)
 var h:=Image.create_empty(256,256,false,Image.FORMAT_RF);h.fill(Color(.04,0,0,1));var c:=Image.create_empty(256,256,false,Image.FORMAT_RF);var col:=Image.create_empty(256,256,false,Image.FORMAT_RGBA8);col.fill(Color(1,1,1,.5));var imgs:Array[Image]=[h,c,col];t.data.import_images(imgs,Vector3(-128,0,-128))
 await get_tree().process_frame
 t.material.set_shader_param("blend_sharpness",.12);t.material.macro_variation_enabled=false
 var tile:=MeshInstance3D.new();tile.mesh=PlaneMesh.new();add_child(tile);a.source_tile=tile
 var p:=a.prepare_live_wetness();print("A151_HEADLESS_UPSTREAM_WET_SHADER ",JSON.stringify(p));if not p.ok:get_tree().quit(1);return
 for wet:float in [0.,.42,.91,0.]:
  t.material.set_shader_param("a151_live_wetness",wet)
  assert(is_equal_approx(float(t.material.get_shader_param("a151_live_wetness")),wet))
 assert(t.collision_mode==0 and t.data.get_regions_active().size()==4 and t.assets.get_texture_count()==3)
 print("A151_WET_UNIFORM_API_PASS_METHOD_ONLY");get_tree().quit(0)
