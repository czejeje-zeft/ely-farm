extends RefCounted
## Exact imported scene receipt. Source build verifies raw SHA; exported PCK
## compares actual imported mesh arrays, transforms, material slots and texture provenance.
const RECEIPT="res://assets/farm-import-attestation/receipt.json"
const RECEIPT_SHA="5f03c205cfb42d45395de6a1e5035538eb8078a938a53f7c9511bf4a36101675"
const SOURCES={
 "res://assets/rice-source/rice-heading-near.glb":"2dbe40c63090330a4797997b1267cebaff277a2c900006cd0ef6b6fedc861977",
 "res://assets/rice-source/rice-maturity-near.glb":"653d56eda9a1a9bd06b15d3eb88bdf2759f8b9bbc65f4c05accc3ab345b00c5f",
 "res://assets/rice-source/rice-seedling-near.glb":"73e644740f0050b008268b27f8b2978b9cd00af8dee9709ac017d0940b0eb0ac",
 "res://assets/rice-source/rice-tillering-near.glb":"8e7890a9b798d29f5a35aeaf37e2a38a4b109f0c2e0b8a4277ef2d03b5a176ef",
 "res://assets/machinery/combine-harvester-lod0.glb":"7fb5e84f802dddf2f7b4917384b2857a4fb531c80cfbe0e8ed112c997d043515"
}
const COMBINE_SOURCE="res://assets/machinery/combine-harvester-lod0.glb"
const COMBINE_BAKED="res://assets/machinery/combine-harvester-exact-a136.scn"
const COMBINE_RECEIPT="res://assets/farm-import-attestation/combine-exact-a136.json"
const COMBINE_RAW_FINGERPRINT="9f6e187144cd219942fec9c82715b04651c932856e4ff801c1f1c837b33b26a7"
const COMBINE_TEXTURE_SHA={"res://assets/machinery/textures/0fc80344595572d575a1cac8e8064eb2408ea2723a20db0b77ebed892036c209.png": "ccf01bf33d41207349da48301401b8cc27f5c0b526253174d30b43ca44d967a6",
 "res://assets/machinery/textures/28b80b413aaca7def9eaf6e5649eaba29f07559ef1b39f5d1447bb599d1ed62f.png": "f1838c6f5a00dfd6bf503ce87a0e5a6a59462cf22b44f7334cd2fa54fc5b8471",
 "res://assets/machinery/textures/8064d052857ecc1d0d390f6e3228a8dc12e689fe79cbd0b50cae17b988cc45cc.png": "d7cedbd62e8019c8b7fbec8f243307bbb8527a77dc0a271eb0088461c0c966a7",
 "res://assets/machinery/textures/86656281e1f3488c12f62f53a62c083a32bb292ede92e65cd7bc45ec1789d4ab.png": "2b5b243dda7557f8d5e484058ac85fdc8d435a277b2175bba5c61b315d184319",
 "res://assets/machinery/textures/c69b96b3d7f385210bd4c7038675bded50896be396027e0a9e171913786f5063.png": "bbb7e93db4bb8762df73931cd27b6096414585dcd80707c86c9c3cba7081b45f"}
static func hash_data(v:Variant)->String:
 var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(var_to_bytes(v));return h.finish().hex_encode()
static func tex_record(t:Texture2D)->Array:
 return [str(t.resource_path),t.get_width(),t.get_height()] if t else []
static func material_record(m:Material)->Array:
 if not m:return []
 if m is not StandardMaterial3D:return [m.get_class(),str(m.resource_path)]
 var p:=m as StandardMaterial3D
 return [p.get_class(),p.albedo_color,p.roughness,p.metallic,p.metallic_specular,p.transparency,p.alpha_scissor_threshold,p.cull_mode,p.normal_enabled,p.normal_scale,p.ao_enabled,p.emission_enabled,p.emission,p.emission_energy_multiplier,p.texture_filter,p.uv1_scale,p.uv1_offset,tex_record(p.albedo_texture),tex_record(p.normal_texture),tex_record(p.roughness_texture),tex_record(p.metallic_texture),tex_record(p.ao_texture),tex_record(p.emission_texture)]
static func walk(n:Node,records:Array,stats:Dictionary)->void:
 var record:Array=[str(n.name),n.get_class(),n.get_child_count()]
 if n is Node3D:record.append(n.transform)
 if n is MeshInstance3D and n.mesh:
  stats.meshes+=1
  var m:Mesh=n.mesh
  var surfaces:Array=[]
  for idx in range(m.get_surface_count()):
   var arrays:=m.surface_get_arrays(idx)
   # Canonical exact vertex/tangent/UV/index payload; packed arrays contain
   # no RenderServer IDs or platform-dependent resource pointers.
   var mat:=material_record(n.get_active_material(idx))
   if mat.size()>0:stats.material_slots+=1
   stats.triangles+=arrays[Mesh.ARRAY_INDEX].size()/3 if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array and arrays[Mesh.ARRAY_INDEX].size()>0 else arrays[Mesh.ARRAY_VERTEX].size()/3
   surfaces.append([m.surface_get_primitive_type(idx),hash_data(arrays),hash_data(mat)])
  record.append(surfaces)
 records.append(record)
 for child in n.get_children():walk(child,records,stats)
static func receipt_for(n:Node)->Dictionary:
 var records:Array=[];var stats={"meshes":0,"triangles":0,"material_slots":0}
 walk(n,records,stats)
 return {"fingerprint":hash_data(records),"nodes":records.size(),"meshes":stats.meshes,"triangles":stats.triangles,"material_slots":stats.material_slots}
static func read_receipt()->Dictionary:
 if not FileAccess.file_exists(RECEIPT) or FileAccess.get_sha256(RECEIPT)!=RECEIPT_SHA:return {}
 var r:Variant=JSON.parse_string(FileAccess.get_file_as_string(RECEIPT))
 return r if r is Dictionary else {}
static func source_ok(path:String,expected:String)->bool:
 if not SOURCES.has(path) or SOURCES[path]!=expected:return false
 if path==COMBINE_SOURCE and FileAccess.file_exists(path):
  # The exact approved raw-development route uses GLTFDocument, not the
  # editor's different LOD/quantized tangent basis.
  if FileAccess.get_sha256(path)!=expected:return false
  for p in COMBINE_TEXTURE_SHA:
   if FileAccess.get_sha256(p)!=COMBINE_TEXTURE_SHA[p]:return false
  var d:=GLTFDocument.new();var s:=GLTFState.new()
  if d.append_from_file(path,s)!=OK:return false
  var raw:=d.generate_scene(s) as Node3D
  if not raw:return false
  var ok:=combine_geometry_ok(receipt_for(raw));raw.free();return ok
 if FileAccess.file_exists(path) and FileAccess.get_sha256(path)!=expected:return false
 var verified:=verified_import(path,expected,read_receipt())
 if not verified:return false
 verified.free();return true
static func verified_import(path:String,expected:String,receipt:Dictionary)->Node3D:
 if not SOURCES.has(path) or SOURCES[path]!=expected or not receipt.has(path):return null
 if path==COMBINE_SOURCE:return verified_baked_combine()
 var item:Dictionary=receipt[path]
 if item.get("raw_sha")!=expected or not ResourceLoader.exists(path,"PackedScene"):return null
 var pack:=load(path) as PackedScene
 if not pack:return null
 var n:=pack.instantiate() as Node3D
 if not n:return null
 var actual:=receipt_for(n)
 for key in actual:
  if actual[key]!=item.get(key):
   n.free();return null
 return n

static func combine_geometry_ok(v:Dictionary)->bool:
 return v.get("fingerprint")==COMBINE_RAW_FINGERPRINT and v.get("nodes")==36 and v.get("meshes")==19 and v.get("material_slots")==31 and v.get("triangles")==45836
static func verified_baked_combine()->Node3D:
 # Stage-only canonical source-derived PackedScene; never fall back to the
 # editor-imported GLB with altered tangent basis.
 if FileAccess.file_exists(COMBINE_SOURCE) or ResourceLoader.exists(COMBINE_SOURCE):return null
 if not FileAccess.file_exists(COMBINE_RECEIPT):return null
 var r:Variant=JSON.parse_string(FileAccess.get_file_as_string(COMBINE_RECEIPT))
 if not r is Dictionary or r.get("raw_sha")!=SOURCES[COMBINE_SOURCE] or r.get("baked_scene")!=COMBINE_BAKED or r.get("source_texture_sha")!=COMBINE_TEXTURE_SHA:return null
 if not r.get("source_fingerprint") is Dictionary or not combine_geometry_ok(r.source_fingerprint):return null
 if not FileAccess.file_exists(COMBINE_BAKED) or FileAccess.get_sha256(COMBINE_BAKED)!=r.get("baked_source_sha") or not ResourceLoader.exists(COMBINE_BAKED,"PackedScene"):return null
 var deps:=ResourceLoader.get_dependencies(COMBINE_BAKED)
 if deps.size()!=5:return null
 var paths:Dictionary={}
 for dep in deps:
  var p:=dep.get_slice("::",dep.get_slice_count("::")-1)
  if not COMBINE_TEXTURE_SHA.has(p) or paths.has(p):return null
  paths[p]=true
 var pack:=load(COMBINE_BAKED) as PackedScene
 if not pack:return null
 var n:=pack.instantiate() as Node3D
 if not n:return null
 if not combine_geometry_ok(receipt_for(n)):
  n.free();return null
 return n
