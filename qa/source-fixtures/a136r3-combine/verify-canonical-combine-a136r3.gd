extends Node
const A=preload("res://farm_import_attestation_s14.gd")
const SRC="res://assets/machinery/combine-harvester-lod0.glb"
const BAKED="res://assets/machinery/combine-harvester-exact-a136.scn"
const RAW_SHA="7fb5e84f802dddf2f7b4917384b2857a4fb531c80cfbe0e8ed112c997d043515"
const RAW_FINGERPRINT="9f6e187144cd219942fec9c82715b04651c932856e4ff801c1f1c837b33b26a7"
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
func exact_json(a:Variant,b:Variant)->bool:
 if typeof(a) in [TYPE_INT,TYPE_FLOAT] and typeof(b) in [TYPE_INT,TYPE_FLOAT]:return float(a)==float(b)
 if typeof(a)!=typeof(b):return false
 if a is Dictionary:
  if a.size()!=b.size():return false
  for k in a:
   if not b.has(k) or not exact_json(a[k],b[k]):return false
  return true
 if a is Array:
  if a.size()!=b.size():return false
  for i in range(a.size()):
   if not exact_json(a[i],b[i]):return false
  return true
 return a==b
func _ready()->void:
 var receipt:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/farm-import-attestation/combine-exact-a136.json"))
 assert(receipt.raw_sha==RAW_SHA and receipt.source_fingerprint.fingerprint==RAW_FINGERPRINT)
 assert(not FileAccess.file_exists(SRC) and not ResourceLoader.exists(SRC))
 assert(FileAccess.get_sha256(BAKED)==receipt.baked_source_sha)
 var pack:=load(BAKED) as PackedScene;assert(pack)
 var n:=pack.instantiate() as Node3D;assert(n)
 var actual:=A.receipt_for(n)
 for key in actual:assert(actual[key]==receipt.source_fingerprint[key])
 var owners:Array=[];owner_records(n,n,owners);assert(owners==receipt.hierarchy_owners)
 var platform:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/farm-import-attestation/combine-exact-a136-platforms.json"))
 var fmt:="etc2" if "--etc2-qa" in OS.get_cmdline_user_args() else "s3tc"
 var expected:Array=receipt.material_textures.duplicate(true)
 for row in expected:
  for role in row.tex:
   var old:Dictionary=row.tex[role]
   if old.is_empty():continue
   var px:Dictionary=platform[fmt][old.path]
   assert(px.width==old.width and px.height==old.height and FileAccess.get_sha256(px.payload)==px.payload_sha)
   old.rgba=px.rgba
 var tex:Array=[];texture_records(n,tex);assert(exact_json(tex,expected))
 var deps:=ResourceLoader.get_dependencies(BAKED)
 assert(deps.size()==5)
 for dep in deps:assert(dep.contains("res://assets/machinery/textures/") and dep.ends_with(".png"))
 n.free()
 print("A136_CANONICAL_PCK_EXACT_PASS ",fmt," ",actual," deps=",deps)
 get_tree().quit(0)
