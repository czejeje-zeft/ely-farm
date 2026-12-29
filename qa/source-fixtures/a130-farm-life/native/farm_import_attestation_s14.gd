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
 if FileAccess.file_exists(path) and FileAccess.get_sha256(path)!=expected:return false
 var verified:=verified_import(path,expected,read_receipt())
 if not verified:return false
 verified.free();return true
static func verified_import(path:String,expected:String,receipt:Dictionary)->Node3D:
 if not SOURCES.has(path) or SOURCES[path]!=expected or not receipt.has(path):return null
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
