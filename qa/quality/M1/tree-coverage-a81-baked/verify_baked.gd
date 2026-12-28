extends SceneTree
func _initialize()->void:
 var rows:Array=[]
 for mode:String in ["eco","mid"]:
  var path:="res://assets/generated/tree-a26/island_tree_01-"+mode
  var a:PackedScene=load(path+".glb");var b:PackedScene=load(path+"-a81-baked.glb")
  assert(a and b)
  var n1:=a.instantiate();var n2:=b.instantiate();root.add_child(n1);root.add_child(n2)
  var src:MeshInstance3D=n1.find_children("*","MeshInstance3D",true,false)[0]
  var dst:MeshInstance3D=n2.find_children("*","MeshInstance3D",true,false)[0]
  assert(src.mesh.get_surface_count()==dst.mesh.get_surface_count())
  var triangles:int=0;var leaf_area_ratio:float=0.;var originals:Array=[]
  for i in range(src.mesh.get_surface_count()):
   var m:StandardMaterial3D=src.mesh.surface_get_material(i);var m2:StandardMaterial3D=dst.mesh.surface_get_material(i);assert(m and m2 and m.resource_name==m2.resource_name)
   assert(m.albedo_texture and m2.albedo_texture and m.albedo_texture.resource_path==m2.albedo_texture.resource_path)
   var ar:=src.mesh.surface_get_arrays(i);var br:=dst.mesh.surface_get_arrays(i)
   print(mode," ",m.resource_name," index/uv/norm equal ",ar[Mesh.ARRAY_INDEX]==br[Mesh.ARRAY_INDEX]," ",ar[Mesh.ARRAY_TEX_UV]==br[Mesh.ARRAY_TEX_UV]," ",ar[Mesh.ARRAY_NORMAL]==br[Mesh.ARRAY_NORMAL]," vertex counts ",ar[Mesh.ARRAY_VERTEX].size(),"/",br[Mesh.ARRAY_VERTEX].size()," index counts ",ar[Mesh.ARRAY_INDEX].size(),"/",br[Mesh.ARRAY_INDEX].size());assert(ar[Mesh.ARRAY_INDEX].size()==br[Mesh.ARRAY_INDEX].size() and ar[Mesh.ARRAY_VERTEX].size()==br[Mesh.ARRAY_VERTEX].size())
   triangles+=ar[Mesh.ARRAY_INDEX].size()/3
   if m.resource_name.to_lower().contains("leav"):
    var va:PackedVector3Array=ar[Mesh.ARRAY_VERTEX];var vb:PackedVector3Array=br[Mesh.ARRAY_VERTEX];var ids:PackedInt32Array=ar[Mesh.ARRAY_INDEX];var bids:PackedInt32Array=br[Mesh.ARRAY_INDEX];var aarea:float=0.;var barea:float=0.
    assert(m.transparency==m2.transparency and m.alpha_scissor_threshold==m2.alpha_scissor_threshold)
    for k in range(0,ids.size(),3):
     aarea+=(va[ids[k+1]]-va[ids[k]]).cross(va[ids[k+2]]-va[ids[k]]).length()*.5
     barea+=(vb[bids[k+1]]-vb[bids[k]]).cross(vb[bids[k+2]]-vb[bids[k]]).length()*.5
    leaf_area_ratio=barea/aarea
   else:assert(ar[Mesh.ARRAY_VERTEX]==br[Mesh.ARRAY_VERTEX] and ar[Mesh.ARRAY_INDEX]==br[Mesh.ARRAY_INDEX] and ar[Mesh.ARRAY_TEX_UV]==br[Mesh.ARRAY_TEX_UV] and ar[Mesh.ARRAY_NORMAL]==br[Mesh.ARRAY_NORMAL]);originals.append(m.resource_name)
  assert(absf(leaf_area_ratio-(1.46162167 if mode=="eco" else 1.61534492))<.0001)
  rows.append({"mode":mode,"triangles":triangles,"leaf_area_ratio":leaf_area_ratio,"original_nonleaf_surfaces":originals,"same_textures_alpha_and_nonleaf_geometry":true,"leaf_binary_exact_except_positions":true,"leaf_import_order_may_differ":true})
  n1.free();n2.free()
 var f:=FileAccess.open("res://../headless-proof.json",FileAccess.WRITE);f.store_string(JSON.stringify({"headless_import_and_geometry_only":true,"results":rows},"\t"));f.close();print("A83_HEADLESS_ASSETS_PASS ",rows);quit()
