extends SceneTree
const A=preload("res://farm_import_attestation_s14.gd")
const SRC="res://assets/machinery/combine-harvester-lod0.glb"
const BAKED="res://assets/machinery/combine-harvester-exact-a136.scn"
const RAW_SHA="7fb5e84f802dddf2f7b4917384b2857a4fb531c80cfbe0e8ed112c997d043515"
const RAW_FINGERPRINT="9f6e187144cd219942fec9c82715b04651c932856e4ff801c1f1c837b33b26a7"
const TEXTURE_SHA={"res://assets/machinery/textures/0fc80344595572d575a1cac8e8064eb2408ea2723a20db0b77ebed892036c209.png": "ccf01bf33d41207349da48301401b8cc27f5c0b526253174d30b43ca44d967a6",
 "res://assets/machinery/textures/28b80b413aaca7def9eaf6e5649eaba29f07559ef1b39f5d1447bb599d1ed62f.png": "f1838c6f5a00dfd6bf503ce87a0e5a6a59462cf22b44f7334cd2fa54fc5b8471",
 "res://assets/machinery/textures/8064d052857ecc1d0d390f6e3228a8dc12e689fe79cbd0b50cae17b988cc45cc.png": "d7cedbd62e8019c8b7fbec8f243307bbb8527a77dc0a271eb0088461c0c966a7",
 "res://assets/machinery/textures/86656281e1f3488c12f62f53a62c083a32bb292ede92e65cd7bc45ec1789d4ab.png": "2b5b243dda7557f8d5e484058ac85fdc8d435a277b2175bba5c61b315d184319",
 "res://assets/machinery/textures/c69b96b3d7f385210bd4c7038675bded50896be396027e0a9e171913786f5063.png": "bbb7e93db4bb8762df73931cd27b6096414585dcd80707c86c9c3cba7081b45f"}
func owner_records(n:Node,root:Node,rows:Array)->void:
 rows.append({"relative_path":str(root.get_path_to(n)),"owner":str(root.get_path_to(n.owner)) if n.owner else ""})
 for child in n.get_children():owner_records(child,root,rows)
func image_record(t:Texture2D)->Dictionary:
 if not t:return {}
 var im:=t.get_image();assert(im)
 if im.is_compressed():assert(im.decompress()==OK)
 im.convert(Image.FORMAT_RGBA8);im.clear_mipmaps()
 return {"path":t.resource_path,"width":im.get_width(),"height":im.get_height(),"rgba":A.hash_data(im.get_data())}
func texture_records(n:Node,rows:Array)->void:
 if n is MeshInstance3D and n.mesh:
  for i in range(n.mesh.get_surface_count()):
   var material:=n.get_active_material(i) as StandardMaterial3D;assert(material)
   var row:Dictionary={"node":str(n.name),"surface":i,"material_hash":A.hash_data(A.material_record(material)),"tex":{}}
   for k in ["albedo_texture","normal_texture","roughness_texture","metallic_texture","ao_texture","emission_texture"]:row.tex[k]=image_record(material.get(k))
   rows.append(row)
 for c in n.get_children():texture_records(c,rows)
func _initialize()->void:
 assert(FileAccess.get_sha256(SRC)==RAW_SHA)
 for p in TEXTURE_SHA:assert(FileAccess.get_sha256(p)==TEXTURE_SHA[p])
 var doc:=GLTFDocument.new();var state:=GLTFState.new();assert(doc.append_from_file(SRC,state)==OK)
 var node:=doc.generate_scene(state) as Node3D;assert(node)
 var raw:=A.receipt_for(node);assert(raw.fingerprint==RAW_FINGERPRINT and raw.nodes==36 and raw.meshes==19 and raw.triangles==45836 and raw.material_slots==31)
 var owners:Array=[];owner_records(node,node,owners);assert(owners.size()==36)
 for r in owners:
  if r.relative_path!=".":assert(r.owner==".")
 var tex:Array=[];texture_records(node,tex);assert(tex.size()==31)
 var packed:=PackedScene.new();assert(packed.pack(node)==OK)
 assert(ResourceSaver.save(packed,BAKED)==OK)
 var loaded:=load(BAKED) as PackedScene;assert(loaded)
 var reload_node:=loaded.instantiate() as Node3D
 var reload:=A.receipt_for(reload_node);assert(reload==raw)
 var owners2:Array=[];owner_records(reload_node,reload_node,owners2);assert(owners2==owners)
 var tex2:Array=[];texture_records(reload_node,tex2);assert(tex2==tex)
 var receipt={"raw_sha":RAW_SHA,"source_texture_sha":TEXTURE_SHA,"source_fingerprint":raw,"baked_scene":BAKED,"baked_source_sha":FileAccess.get_sha256(BAKED),"hierarchy_owners":owners,"material_textures":tex}
 var f:=FileAccess.open("res://assets/farm-import-attestation/combine-exact-a136.json",FileAccess.WRITE);f.store_string(JSON.stringify(receipt,"\t"));f.close()
 reload_node.free();node.free()
 print("A136_COMBINE_EXACT_RAW_BAKE_RELOAD_PASS ",raw," sha=",receipt.baked_source_sha)
 quit(0)
