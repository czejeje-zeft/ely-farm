extends RefCounted
## Exact accepted R5 native owner, no override/tessellation/geometry replacement.
const ROOT:=Vector3(-128.,0.,-128.)
const CENTER:=Vector2(-73.,-70.5)
const TILE:=Rect2(-92.,-109.,38.,50.)
const A57:=Rect2(-88.,-107.,31.,31.5)
const ROADS:Array[Rect2]=[Rect2(-195.,-5.,390.,6.),Rect2(-65.,-65.,5.,60.),Rect2(140.,-70.,6.,65.)]
const SOURCE_SHA:="fb5b8bcaa44baa2c59116d589eb8760d0606d0c3bc280662d03052ccd47091b9"
const CANDIDATE_SHA:="72cd4820dd7a708bd72ca1403a21bc5ed9eb0631515f21bf266a1f5baa15970f"
const HEIGHT_SHA:="bc455f4a3eb55bf649c6550c658fad25d4c6bcf52ed564753a371637aff7cb24"
const COLOR_SHA:="2bbdb573c692b587070f592ab0a73c3fa68fb95e9aeefbd24474643640a5a0de"
var terrain:Terrain3D
var material:Terrain3DMaterial
var original:Dictionary={}
var original_assets:Array[Terrain3DTextureAsset]=[]
var alt:Terrain3DTextureAsset
var source:PackedByteArray
var candidate:PackedByteArray
var heights:PackedByteArray
var colors:PackedByteArray
var state:int=0
var expected_colors:PackedByteArray
var mapping:Dictionary={}
func sha(b:PackedByteArray)->String:
 var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(b);return h.finish().hex_encode()
func body()->Dictionary:
 return {"terrain_id":terrain.get_instance_id(),"data_id":terrain.data.get_instance_id(),"assets_id":terrain.assets.get_instance_id(),"material_id":material.get_instance_id(),"collision_mode":terrain.collision_mode,"vertex_spacing":terrain.vertex_spacing,"region_count":terrain.data.get_regions_active().size(),"render_layers":terrain.render_layers,"cast_shadows":terrain.cast_shadows,"transform":str(terrain.global_transform),"mesh_size":terrain.mesh_size,"tessellation_level":terrain.tessellation_level}
func asset(a:Terrain3DTextureAsset)->Dictionary:
 return {"id":a.id,"name":a.name,"uv_scale":a.uv_scale,"normal_depth":a.normal_depth,"roughness":a.roughness,"ao_strength":a.ao_strength,"ao_light_affect":a.ao_light_affect,"detiling_rotation":a.detiling_rotation,"detiling_shift":a.detiling_shift,"albedo_color":str(a.albedo_color),"displacement_scale":a.displacement_scale,"displacement_offset":a.displacement_offset,"albedo_id":a.albedo_texture.get_instance_id(),"normal_id":a.normal_texture.get_instance_id()}
func original_asset_state()->Array:
 var rows:Array=[];for i in range(3):rows.append(asset(terrain.assets.get_texture_asset(i)))
 return rows
func active_code()->String:return RenderingServer.shader_get_code(material.get_shader_rid())
func rect_distance(r:Rect2,p:Vector2)->float:return Vector2(maxf(maxf(r.position.x-p.x,p.x-r.end.x),0.),maxf(maxf(r.position.y-p.y,p.y-r.end.y),0.)).length()
func edge(r:Rect2,p:Vector2)->float:return minf(minf(p.x-r.position.x,r.end.x-p.x),minf(p.y-r.position.y,r.end.y-p.y))
func clearance(p:Vector2,stream:Dictionary,disks:Array)->float:
 var d:float=minf(edge(TILE,p),rect_distance(A57,p))
 for r in ROADS:d=minf(d,rect_distance(r,p))
 var c:=Vector2i(floori(p.x/.5),floori(p.y/.5))
 for dz in range(-4,5):
  for dx in range(-4,5):
   var q:=c+Vector2i(dx,dz)
   if stream.has(q):d=minf(d,p.distance_to((Vector2(q)+Vector2(.5,.5))*.5)-.355)
 for row in disks:d=minf(d,p.distance_to(Vector2(row.xz[0],row.xz[1]))-float(row.radius_m))
 return d
func source_word(q:Vector2i)->int:return source.decode_u32((q.y*256+q.x)*4) if q.x>=0 and q.x<256 and q.y>=0 and q.y<256 else 4
func build_map(contacts:Dictionary)->Dictionary:
 if source.size()!=256*256*4 or contacts.get("eligible_stream_count",0)!=2046 or contacts.get("lawn_sites_exact",0)!=1677 or contacts.get("dynamic_tree_root_count",0)!=8 or contacts.get("stone_contact_count",0)!=19 or contacts.contact_disks.size()!=142:return {"ok":false,"reason":"exact source contact receipt count"}
 var stream:Dictionary={};for r in contacts.eligible_stream_cells:stream[Vector2i(int(r[0]),int(r[1]))]=true
 var dirs:Array[Vector2i]=[Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
 var seed:=Vector2i(roundi((CENTER.x+128.)*2.),roundi((CENTER.y+128.)*2.))
 if source_word(seed)!=(1<<27):return {"ok":false,"reason":"exact pure-earth seed"}
 var component:Dictionary={seed:true};var work:Array[Vector2i]=[seed]
 while not work.is_empty():
  var p:Vector2i=work.pop_back()
  for d in dirs:
   var q:Vector2i=p+d
   if not component.has(q) and source_word(q)==(1<<27):component[q]=true;work.append(q)
 if component.size()!=28:return {"ok":false,"reason":"natural pure-earth component changed","size":component.size()}
 candidate=source.duplicate();var hist:Dictionary={"128":0,"180":0,"255":0};var minimum:float=100.;var cells:int=0;var rows:Array=[]
 var ordered:Array=component.keys();ordered.sort_custom(func(a,b):return a.y*256+a.x<b.y*256+b.x)
 for q:Vector2i in ordered:
  var p:=Vector2(q)*.5+Vector2(-128.,-128.);var clear:=clearance(p,stream,contacts.contact_disks);minimum=minf(minimum,clear)
  if clear<=.8:return {"ok":false,"reason":"protected component contact clearance","point":str(p),"clearance":clear}
  var dist:float=5.
  for dz in range(-3,4):
   for dx in range(-3,4):
    if not component.has(q+Vector2i(dx,dz)):dist=minf(dist,Vector2(dx,dz).length()*.5)
  var weight:int=roundi(minf(dist,1.)*255.);var key:String=str(weight)
  if not hist.has(key):return {"ok":false,"reason":"natural boundary weight"}
  hist[key]+=1
  candidate.encode_u32((q.y*256+q.x)*4,(1<<27)|(3<<22)|(weight<<14))
  cells+=int(component.has(q+Vector2i.RIGHT) and component.has(q+Vector2i.DOWN) and component.has(q+Vector2i(1,1)))
  rows.append({"xz":[p.x,p.y],"weight":weight,"clearance_m":clear})
 if hist!={"128":15,"180":5,"255":8} or cells!=17 or absf(minimum-.9197548783981961)>1e-5 or sha(candidate)!=CANDIDATE_SHA:return {"ok":false,"reason":"exact component mapping hash mismatch","hist":hist,"cells":cells,"minimum":minimum,"candidate_sha256":sha(candidate)}
 return {"ok":true,"natural_component_vertices":28,"full_cells":17,"weights":hist,"min_protected_clearance_m":minimum,"source_sha256":sha(source),"candidate_sha256":sha(candidate),"rows":rows,"protected_padding_m":.8,"not_circular_mask":true}
func grid(raw:PackedByteArray,save_color:bool=false)->Dictionary:
 var actual:=PackedByteArray();actual.resize(raw.size());var observed_colors:=PackedByteArray();var bad:int=0;var visible:int=0;var max_h:float=0.
 for z in range(256):
  for x in range(256):
   var i:int=(z*256+x)*4;var p:Vector3=ROOT+Vector3(x*.5,0.,z*.5);var expect:int=raw.decode_u32(i);var got:int=terrain.data.get_control(p);actual.encode_u32(i,got)
   if got!=expect:bad+=1
   if (expect&4)==0:
    visible+=1;var y:float=terrain.data.get_height(p)
    if not is_finite(y):bad+=1
    else:max_h=maxf(max_h,absf(y-heights.decode_float(i)))
    var col:Color=terrain.data.get_color(p);observed_colors.append_array(PackedFloat32Array([col.r,col.g,col.b,col.a]).to_byte_array())
 if save_color:expected_colors=observed_colors
 return {"ok":bad==0 and visible==4237 and max_h<1e-6 and observed_colors==expected_colors,"bad":bad,"visible":visible,"max_height_error_m":max_h,"native_control_sha256":sha(actual),"expected_control_sha256":sha(raw),"native_color_sha256":sha(observed_colors),"color_exact":observed_colors==expected_colors}
func setup(t:Terrain3D,binding:Dictionary,contacts:Dictionary)->Dictionary:
 terrain=t;material=t.material
 if t.collision_mode!=0 or t.vertex_spacing!=.5 or t.tessellation_level!=0 or t.data.get_regions_active().size()!=4 or t.assets.get_texture_count()!=3 or material.shader_override_enabled or material.buffer_shader_override_enabled:return {"ok":false,"reason":"exact accepted R5 owner"}
 for i in range(3):
  var a:Terrain3DTextureAsset=t.assets.get_texture_asset(i)
  if not a or a.id!=i or a.displacement_scale!=0. or a.displacement_offset!=0. or a.detiling_rotation!=0. or a.detiling_shift!=0.:return {"ok":false,"reason":"exact original texture asset"}
  original_assets.append(a)
 if not is_equal_approx(original_assets[1].uv_scale,1./2.3) or not is_equal_approx(original_assets[0].uv_scale,.7142857) or not is_equal_approx(original_assets[2].uv_scale,.5) or material.macro_variation_enabled or not is_equal_approx(float(material.get_shader_param("blend_sharpness")),.12):return {"ok":false,"reason":"exact accepted R5 source UV/scalars"}
 var root:String="res://a139-world-pilot/"
 source=FileAccess.get_file_as_bytes(root+"control.rf");heights=FileAccess.get_file_as_bytes(root+"height.rf");colors=FileAccess.get_file_as_bytes(root+"color-dry.rgba")
 for row in [["control.rf",source,SOURCE_SHA],["height.rf",heights,HEIGHT_SHA],["color-dry.rgba",colors,COLOR_SHA]]:
  if sha(row[1])!=row[2] or binding.outputs.get("a139-world-pilot/"+str(row[0]),"")!=row[2]:return {"ok":false,"reason":"exact accepted R5 raw map "+str(row[0])}
 mapping=build_map(contacts)
 if not mapping.ok:return mapping
 var code:=active_code()
 if code.is_empty():return {"ok":false,"reason":"active native shader readback"}
 var g:=grid(source,true)
 if not g.ok or g.native_control_sha256!=SOURCE_SHA:return {"ok":false,"reason":"exact R5 native original map","grid":g}
 original={"body":body(),"assets":original_asset_state(),"shader_sha256":code.sha256_text(),"grid":g}
 var earth:=original_assets[1];alt=Terrain3DTextureAsset.new();alt.id=3;alt.name="earth_true_2p3m"
 alt.uv_scale=earth.uv_scale*2.;alt.normal_depth=earth.normal_depth;alt.roughness=earth.roughness;alt.ao_strength=earth.ao_strength;alt.ao_light_affect=earth.ao_light_affect;alt.detiling_rotation=earth.detiling_rotation;alt.detiling_shift=earth.detiling_shift;alt.albedo_color=earth.albedo_color;alt.displacement_scale=earth.displacement_scale;alt.displacement_offset=earth.displacement_offset;alt.albedo_texture=earth.albedo_texture;alt.normal_texture=earth.normal_texture
 return {"ok":true,"original":original,"mapping":mapping,"alternate_asset":asset(alt),"effective_source_width_m":4.6,"effective_corrected_width_m":2.3}
func import_raw(raw:PackedByteArray)->void:
 var h:=Image.create_from_data(256,256,false,Image.FORMAT_RF,heights);var c:=Image.create_from_data(256,256,false,Image.FORMAT_RF,raw);var col:=Image.create_from_data(256,256,false,Image.FORMAT_RGBA8,colors)
 var maps:Array[Image]=[h,c,col];terrain.data.import_images(maps,ROOT)
func receipt(variant:int,raw:PackedByteArray)->Dictionary:
 var g:=grid(raw);var code:String=active_code().sha256_text();var native_uv:Variant=RenderingServer.material_get_param(material.get_material_rid(),"_texture_uv_scale_array")
 var good:bool=g.ok and g.native_control_sha256==sha(raw) and body()==original.body and original_asset_state()==original.assets and code==original.shader_sha256 and not material.shader_override_enabled and not material.buffer_shader_override_enabled and terrain.assets.get_texture_count()==(3 if variant==0 else 4)
 var uv_rows:Array=[]
 if not (native_uv is PackedFloat32Array or native_uv is PackedFloat64Array or native_uv is Array) or native_uv.size()<(3 if variant==0 else 4):good=false
 else:
  for i in range(3 if variant==0 else 4):
   uv_rows.append(float(native_uv[i]));if not is_equal_approx(float(native_uv[i]),terrain.assets.get_texture_asset(i).uv_scale):good=false
 if variant!=0:good=good and terrain.assets.get_texture_asset(3)==alt and alt.albedo_texture==original_assets[1].albedo_texture and alt.normal_texture==original_assets[1].normal_texture and is_equal_approx(alt.uv_scale,original_assets[1].uv_scale*2.)
 return {"ok":good,"variant":variant,"grid":g,"body_exact":body()==original.body,"assets_exact":original_asset_state()==original.assets,"active_shader_sha256":code,"native_uv_scales":uv_rows,"texture_count":terrain.assets.get_texture_count(),"collision_disabled":terrain.collision_mode==0,"no_shader_override":not material.shader_override_enabled,"tessellation_level":terrain.tessellation_level}
func configure(variant:int)->Dictionary:
 if variant==0:
  import_raw(source);terrain.assets.set_texture_list(original_assets)
 elif variant==1:
  var all:Array[Terrain3DTextureAsset]=original_assets.duplicate();all.append(alt);terrain.assets.set_texture_list(all);import_raw(source)
 elif variant==2:
  if state!=1:return {"ok":false,"reason":"unmodified asset comparison required first"}
  import_raw(candidate)
 else:return {"ok":false,"reason":"unknown native state"}
 state=variant
 await terrain.get_tree().process_frame;await terrain.get_tree().physics_frame
 return receipt(variant,candidate if variant==2 else source)
func reset_owner()->bool:
 if not terrain or original.is_empty():return false
 var r:Dictionary=await configure(0);return r.ok
