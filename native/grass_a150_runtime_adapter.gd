extends RefCounted
## A150 runtime extracted from accepted exact A145 R4. Original MultiMesh owners,
## site transforms, masks, physical heightfield and mid/far LOD are untouched.
const Tiller=preload("res://grass_a145_tiller.gd")
const LEAF=preload("res://grass_a145_a74_contact_control.gdshader")
const SOURCE_SHA="5c112d270889bf616cd5a7f1ddd3e5eb94e5c2a8a27b1387dfcff4de6d7a93f4"
const TEX_SHA={"bermuda-leaf-10-color.png":"0d927b1b8d8c6accf5d594e43fc2b2bc9c68c7e5f8f97941e140adf6cd1ec13f","bermuda-leaf-10-normal.png":"1da41d4941dc59896cb6659318d22fd8b8d7a9965c61349909f359795dfaeea3","bermuda-leaf-9-color.png":"f4bf4b190c12c36b3937122cff79e65cc2421ed09674314bd14891253476eb53","bermuda-leaf-9-normal.png":"b700bec0df928525a0faac34c434ee57b89e34684598d5a08f4c3beb5992a195"}
var lawn:Node3D
var ground:Node3D
var rows:Array=[]
var grid_tex:ImageTexture
var coverage_tex:Texture2D
var grid_corner:Vector2
var grid_step:Vector2
var grid_dims:Vector2i
var cover_corner:Vector2
var cover_extent:Vector2
var initial_sites_sha:String
var mask_sha:String
var grid_sha:String
var mode:=0
var root_samples:Array=[]
func raw_sha(b:PackedByteArray)->String:
 var ctx:=HashingContext.new();ctx.start(HashingContext.HASH_SHA256);ctx.update(b);return ctx.finish().hex_encode()
func sites_sha()->String:return JSON.stringify(lawn.sites).sha256_text()
func grid_from_physical(mesh_node:MeshInstance3D)->Dictionary:
 if not mesh_node.mesh or not mesh_node.global_basis.is_equal_approx(Basis.IDENTITY):return {}
 var a:=mesh_node.mesh.surface_get_arrays(0);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX]
 if v.size()<4:return {}
 var nx:int=0;var z0:float=v[0].z
 for i in v.size():
  if absf(v[i].z-z0)>.000001:break
  nx+=1
 if nx<2 or v.size()%nx!=0:return {}
 var nz:int=v.size()/nx
 if nz<2 or ix.size()!=(nx-1)*(nz-1)*6:return {}
 var sx:float=v[1].x-v[0].x;var sz:float=v[nx].z-v[0].z
 if sx<=0. or sz<=0.:return {}
 var hh:=PackedFloat32Array();hh.resize(v.size());var k:int=0
 for z in nz:
  for x in nx:
   var i:int=z*nx+x;var p:Vector3=v[i]
   if absf(p.x-(v[0].x+sx*x))>.0002 or absf(p.z-(v[0].z+sz*z))>.0002:return {}
   hh[i]=(mesh_node.global_transform*p).y
   if x<nx-1 and z<nz-1:
    var expected:Array=[i,i+1,i+nx,i+1,i+nx+1,i+nx]
    for want in expected:
     if ix[k]!=want:return {}
     k+=1
 var raw:PackedByteArray=hh.to_byte_array()
 var im:=Image.create_from_data(nx,nz,false,Image.FORMAT_RF,raw)
 var root:Vector3=mesh_node.global_transform*v[0]
 return {"texture":ImageTexture.create_from_image(im),"corner":Vector2(root.x,root.z),"step":Vector2(sx,sz),"dims":Vector2i(nx,nz),"sha256":raw_sha(raw),"physical_vertices":v.size(),"source_triangles":ix.size()/3}
func material_params(m:ShaderMaterial)->Dictionary:
 var d:Dictionary={}
 for item in m.shader.get_shader_uniform_list():d[item.name]=m.get_shader_parameter(item.name)
 return d
func setup(estate:Node)->Dictionary:
 if estate==null or not rows.is_empty():return {"ok":false,"reason":"invalid or duplicate runtime install"}
 lawn=estate.lawn_a54;ground=estate.ground57
 if not is_instance_valid(lawn) or not is_instance_valid(ground) or lawn.sites.size()!=1677 or lawn.batches.size()!=12:return {"ok":false,"reason":"exact A54 local lawn owner unavailable"}
 var ground_mesh:MeshInstance3D=ground.mesh_node
 var gm:ShaderMaterial=estate.micro60.base_mat
 if not is_instance_valid(ground_mesh) or ground_mesh.get_child_count()==0 or not gm:return {"ok":false,"reason":"actual A57 physical source missing"}
 var mask:Variant=gm.get_shader_parameter("lawn_coverage125")
 if not mask is Texture2D:return {"ok":false,"reason":"exact A125 runtime coverage missing"}
 var pbr:Variant=gm.get_shader_parameter("lawn_pbr125")
 if not pbr is Texture2D or raw_sha(pbr.get_image().get_data())!="2329fbe2d8180e71fb62601fbec3cdec84831d90acc40ba4d1f1c5e042d3de20":return {"ok":false,"reason":"A145 approved exact A125 PBR payload mismatch"}
 coverage_tex=mask
 var im:Image=coverage_tex.get_image()
 if not im or im.get_size()!=Vector2i(320,320) or im.get_format()!=Image.FORMAT_RG8:return {"ok":false,"reason":"actual A125 coverage format/size"}
 mask_sha=raw_sha(im.get_data());cover_corner=gm.get_shader_parameter("lawn_mask_corner125");cover_extent=gm.get_shader_parameter("lawn_mask_size125")
 if cover_extent!=Vector2(80.,80.):return {"ok":false,"reason":"coverage extent"}
 var g:=grid_from_physical(ground_mesh)
 if g.is_empty():return {"ok":false,"reason":"actual physical A57 triangle grid mismatch"}
 grid_tex=g.texture;grid_corner=g.corner;grid_step=g.step;grid_dims=g.dims;grid_sha=g.sha256
 initial_sites_sha=sites_sha()
 if mask_sha!="f68d5ce4cc1b2eef6d7ddf54fd811066d584bee5c2112bd58b6aaafc21002330" or grid_sha!="1acee066d4c505db604edc56a5e3652bd5cb1185df803aec1e52214f42f4a7eb" or initial_sites_sha!="bcc69600eab5b8a98532d7354a225a441eb02275fe31ed46fdb328c407629639":return {"ok":false,"reason":"A145 approved exact coverage, A57 grid or sites SHA mismatch"}
 var gen:=Tiller.new()
 for v in range(4):
  var key:String=str(v)+":0";var mm:MultiMesh=lawn.batches.get(key)
  if not mm or not mm.mesh is ArrayMesh:return {"ok":false,"reason":"missing actual near mesh "+key}
  var m:=mm.mesh.surface_get_material(0) as ShaderMaterial
  if not m or not m.shader.resource_path.ends_with("grass_a74_leaf.gdshader") or m.shader.code.sha256_text()!=SOURCE_SHA or int(m.get_shader_parameter("lod"))!=0:return {"ok":false,"reason":"A74 exact near shader mismatch"}
  var params:=material_params(m)
  for texkey in ["leaf_color","leaf_normal"]:
   if not params.get(texkey) is Texture2D or not str(params[texkey].resource_path).ends_with("bermuda-leaf-%d-%s.png"%[9+v%2,"color" if texkey=="leaf_color" else "normal"]):return {"ok":false,"reason":"exact tracked photographed blade texture mismatch "+key}
   var tex_path:String=params[texkey].resource_path
   if FileAccess.get_sha256(tex_path)!=TEX_SHA[tex_path.get_file()]:return {"ok":false,"reason":"exact source texture SHA mismatch "+tex_path}
  var built:=gen.build(mm.mesh,v)
  if not built.ok:return {"ok":false,"reason":"candidate source mesh "+str(built)}
  var candidate:ArrayMesh=built.mesh;candidate.surface_set_material(0,m)
  if int(built.stats.triangles)!=9240 or int(lawn.mesh_stats[key].triangles)!=9240:return {"ok":false,"reason":"exact A145 triangle budget"}
  rows.append({"key":key,"owner":mm,"original_mesh":mm.mesh,"original_stats":lawn.mesh_stats[key].duplicate(true),"material":m,"shader":m.shader,"params":params,"candidate":candidate,"stats":built.stats})
 if rows.size()!=4:return {"ok":false,"reason":"four original near owner gates"}
 return {"ok":true,"near_owners":4,"source_site_count":1677,"coverage_sha256":mask_sha,"height_grid_sha256":grid_sha,"height_grid_dims":[grid_dims.x,grid_dims.y],"actual_physical_vertices":g.physical_vertices,"actual_source_triangles":g.source_triangles,"mid_far_stream_unchanged":true}
func fixed_receipt()->Dictionary:
 var owners:Dictionary={}
 for key in lawn.batches:
  var mm:MultiMesh=lawn.batches[key]
  owners[key]={"multimesh":mm.get_instance_id(),"count":mm.instance_count,"visible":mm.visible_instance_count,"buffer_sha256":raw_sha(mm.buffer.to_byte_array())}
  if not str(key).ends_with(":0"):
   owners[key]["mesh"]=mm.mesh.get_instance_id()
   owners[key]["material"]=mm.mesh.surface_get_material(0).get_instance_id()
 var nodes:Array=[]
 for n in lawn.find_children("*","MultiMeshInstance3D",true,false):
  nodes.append([n.get_instance_id(),str(n.global_transform),n.cast_shadow,n.layers])
 return {"sites_sha256":sites_sha(),"mask_sha256":raw_sha(coverage_tex.get_image().get_data()),"height_grid_sha256":raw_sha(grid_tex.get_image().get_data()),"owners":owners,"nodes":nodes}
# Read current A55 live parameters on every transition. No frozen wind, no
# stale installation-time weather restore, no per-frame loop or new material.
func live_params()->Array:
 var result:Array=[]
 for row in rows:
  var m:ShaderMaterial=row.material
  var p:Dictionary={}
  for k in row.params:p[k]=m.get_shader_parameter(k)
  result.append(p)
 return result
func apply_swap(next:int,live:Array)->void:
 for i in rows.size():
  var row:Dictionary=rows[i]
  var mm:MultiMesh=row.owner;var m:ShaderMaterial=row.material
  m.shader=LEAF if next==2 else row.shader
  for k in live[i]:
   if live[i][k]!=null:m.set_shader_parameter(k,live[i][k])
  if next==2:
   m.set_shader_parameter("exact_coverage",coverage_tex);m.set_shader_parameter("coverage_corner",cover_corner);m.set_shader_parameter("coverage_extent",cover_extent)
   m.set_shader_parameter("physical_height_grid",grid_tex);m.set_shader_parameter("height_corner",grid_corner);m.set_shader_parameter("height_step",grid_step);m.set_shader_parameter("height_dimensions",grid_dims)
  mm.mesh=row.candidate if next==2 else row.original_mesh
  lawn.meshes[row.key]=mm.mesh;lawn.mesh_stats[row.key]=row.stats if next==2 else row.original_stats
 mode=next
func owner_gate(expected:Dictionary,live:Array)->bool:
 if fixed_receipt()!=expected or sites_sha()!=initial_sites_sha or live_params()!=live:return false
 for row in rows:
  var mm:MultiMesh=row.owner
  if mm.mesh!=(row.candidate if mode==2 else row.original_mesh) or mm.mesh.surface_get_material(0)!=row.material:return false
  if row.material.shader!=(LEAF if mode==2 else row.shader):return false
 return true
func transition_gate(expected:Dictionary,live:Array)->bool:return owner_gate(expected,live)
func set_enabled(enabled:bool)->bool:
 if rows.size()!=4 or not is_instance_valid(lawn):return false
 var next:int=2 if enabled else 0
 if next==mode:return true
 var prior:int=mode;var before:=fixed_receipt();var live:=live_params()
 apply_swap(next,live)
 if not transition_gate(before,live):
  apply_swap(prior,live)
  assert(owner_gate(before,live),"A150 exact owner rollback failed")
  return false
 return true
func restore()->bool:return set_enabled(false)
func root_world_receipt()->Dictionary:
 var im:Image=coverage_tex.get_image();var heights:Image=grid_tex.get_image()
 var counts:Dictionary={};var samples:Array=[]
 for row in rows:
  var mm:MultiMesh=row.owner
  var ar:=mm.mesh.surface_get_arrays(0)
  var roots:Dictionary={}
  for p:Vector2 in ar[Mesh.ARRAY_TEX_UV2]:roots[p]=true
  if mode==0:return {"ok":false,"reason":"root receipt needs contact mode"}
  var n:MultiMeshInstance3D=null
  for kid in lawn.find_children("*","MultiMeshInstance3D",true,false):
   if kid.multimesh==mm:n=kid;break
  if not n or roots.size()!=770:return {"ok":false,"reason":"source per-blade roots or owner identity"}
  var eligible:int=0;var outside:int=0
  for idx in mm.visible_instance_count:
   var pose:Transform3D=n.global_transform*mm.get_instance_transform(idx)
   for uv:Vector2 in roots:
    var w:Vector3=pose*Vector3(uv.x,0.,uv.y)
    var p:=Vector2(w.x,w.z);var mask:Vector2=(p-cover_corner)/cover_extent;var q:Vector2=(p-grid_corner)/grid_step
    if mask.x<0. or mask.y<0. or mask.x>=1. or mask.y>=1. or q.x<0. or q.y<0. or q.x>grid_dims.x-1 or q.y>grid_dims.y-1:outside+=1;continue
    var pix:=Vector2i(floor(mask.x*320.),floor(mask.y*320.));var rg:Color=im.get_pixelv(pix)
    if rg.r<.5:continue
    eligible+=1
    if samples.size()<120 and eligible%23==0:
     var ij:=Vector2i(clampi(floori(q.x),0,grid_dims.x-2),clampi(floori(q.y),0,grid_dims.y-2))
     var f:=q-Vector2(ij)
     var a:float=heights.get_pixelv(ij).r;var b:float=heights.get_pixelv(ij+Vector2i(1,0)).r;var c:float=heights.get_pixelv(ij+Vector2i(0,1)).r;var d:float=heights.get_pixelv(ij+Vector2i(1,1)).r
     var y:float=a+f.x*(b-a)+f.y*(c-a) if f.x+f.y<=1. else d+(1.-f.x)*(c-d)+(1.-f.y)*(b-d)
     samples.append({"world_xz":[w.x,w.z],"physical_height":y,"root_embed_y":y-.003})
  counts[row.key]={"visible_instances":mm.visible_instance_count,"distinct_roots_per_tile":roots.size(),"eligible_R_coverage_and_physical_grid":eligible,"outside_grid_or_mask":outside}
 return {"ok":true,"mode":mode,"by_owner":counts,"cpu_interpolation_samples":samples,"embed_m":.003,"G_thinning_shader_only":true}
func proof()->Dictionary:
 var result:Array=[]
 for row in rows:
  var mm:MultiMesh=row.owner
  result.append({"key":row.key,"same_material_owner":mm.mesh.surface_get_material(0)==row.material,"candidate_active":mm.mesh==row.candidate,"triangle_budget":row.stats.triangles,"original_triangles":row.original_stats.triangles,"visible":mm.visible_instance_count})
 return {"runtime_review_only":true,"mode":mode,"rows":result,"fixed":fixed_receipt(),"site_count":lawn.sites.size(),"far_mid_stream_untouched":true}
