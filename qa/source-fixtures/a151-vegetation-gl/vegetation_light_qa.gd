extends Node
# QA-only adapter, called after ordinary New/Save/Continue gates by native route.
# This addon NEVER changes world clock, terrain, weather, or camera.
const COLORS={"cal2":Color(.65,.45,.85),"cal3":Color(.45,.85,.65),"island_near_leaf":Color(0.,1.,1.),"island_near_branch":Color(1.,0.,1.),"island_near_trunk":Color(0.,0.,1.),"island_mid_leaf":Color(1.,.15,.3),"island_mid_branch":Color(.25,.15,1.),"island_mid_trunk":Color(.15,.9,.2),"island_far_6":Color(1.,.4,0.),"island_far_other":Color(.9,.9,.1),"island6_leaf":Color(.05,.6,.95),"island6_branch":Color(.92,.05,.74),"island6_trunk":Color(.33,.25,.64)}
const CAL_SPEC=.4859543655104731
const BRANCH_SPEC=.29402104573733207
var targets:Array[Dictionary]=[]
var target_keys:Dictionary={}
var standard_saved:Array[Dictionary]=[]
var marker_world:Array=[]
var report:Dictionary={}
var rows:Array=[]
var capture_callback:Callable
var state_callback:Callable
func project_to_raster(cam:Camera3D,point:Vector3,raster:Vector2i)->Dictionary:
 assert(is_instance_valid(cam) and raster.x>0 and raster.y>0)
 var rect:Rect2=cam.get_viewport().get_visible_rect()
 assert(rect.size.x>0. and rect.size.y>0.)
 assert(not cam.is_position_behind(point),"calibration witness behind camera")
 var aspect_error:=absf((rect.size.x/rect.size.y)/(float(raster.x)/float(raster.y))-1.)
 assert(aspect_error<=.002,"logical viewport/raster aspect mismatch")
 var logical:=cam.unproject_position(point)
 assert(rect.has_point(logical),"calibration witness outside logical viewport")
 var normalized:Vector2=(logical-rect.position)/rect.size
 var mapped:Vector2=normalized*Vector2(raster)
 var pixel:=Vector2i(roundi(mapped.x),roundi(mapped.y))
 assert(pixel.x>=5 and pixel.y>=5 and pixel.x<raster.x-5 and pixel.y<raster.y-5,"calibration witness not safely inside actual raster")
 return {"pixel":[pixel.x,pixel.y],"logical_pixel":[logical.x,logical.y],"logical_rect":[rect.position.x,rect.position.y,rect.size.x,rect.size.y],"raster_size":[raster.x,raster.y],"normalized":[normalized.x,normalized.y],"aspect_error":aspect_error}
func uniforms(m:ShaderMaterial)->Dictionary:
 var d:Dictionary={}
 for u in m.shader.get_shader_uniform_list():
  d[u.name]=m.get_shader_parameter(u.name)
 return d
func val(v:Variant)->Variant:
 if v is Resource:return {"id":str(v.get_instance_id()),"path":v.resource_path}
 if v is Dictionary:
  var d:Dictionary={}
  for k in v:d[str(k)]=val(v[k])
  return d
 if v is Array:
  var a:Array=[]
  for x in v:a.append(val(x))
  return a
 if typeof(v) in [TYPE_BOOL,TYPE_INT,TYPE_FLOAT,TYPE_STRING,TYPE_NIL]:return v
 return str(v)
func material_witness(m:Material)->Dictionary:
 var d:Dictionary={"id":str(m.get_instance_id()),"class":m.get_class(),"resource":m.resource_path}
 if m is ShaderMaterial:
  d["shader"]=m.shader.resource_path;d["code_sha256"]=m.shader.code.sha256_text();d["params"]=val(uniforms(m))
 elif m is StandardMaterial3D:
  for k in ["albedo_color","albedo_texture","normal_enabled","normal_texture","normal_scale","roughness","roughness_texture","roughness_texture_channel","metallic","metallic_specular","metallic_texture","metallic_texture_channel","ao_enabled","ao_texture","ao_texture_channel","backlight_enabled","backlight","emission_enabled","emission","emission_energy_multiplier","transparency","alpha_scissor_threshold","alpha_antialiasing_mode","alpha_antialiasing_edge","shading_mode","cull_mode","uv1_scale","uv1_offset","uv1_triplanar","texture_filter"]:
   d[k]=val(m.get(k))
 return d
func scene_owner(n:Node)->String:
 var p:=n
 while p:
  if not p.scene_file_path.is_empty():return p.scene_file_path
  p=p.get_parent()
 return ""
func mesh_for(n:GeometryInstance3D)->Mesh:
 if n is MeshInstance3D:return n.mesh
 if n is MultiMeshInstance3D and n.multimesh:return n.multimesh.mesh
 return null
func active_mat(n:GeometryInstance3D,i:int)->Material:
 if n.material_override:return n.material_override
 if n is MeshInstance3D:return n.get_active_material(i)
 return mesh_for(n).surface_get_material(i)
func visible_meshes(root:Node)->Array[GeometryInstance3D]:
 var a:Array[GeometryInstance3D]=[]
 for n in root.find_children("*","GeometryInstance3D",true,false):
  if n.is_visible_in_tree() and mesh_for(n)!=null and n.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:a.append(n)
 return a
func node_witness(n:GeometryInstance3D)->Dictionary:
 var d:Dictionary={"node":str(n.get_path()),"transform":str(n.global_transform),"mesh":str(mesh_for(n).get_instance_id()),"cast_shadow":n.cast_shadow,"layers":n.layers,"visible":n.is_visible_in_tree()}
 if n is MultiMeshInstance3D:
  d["multimesh_id"]=str(n.multimesh.get_instance_id());d["buffer_sha256"]=n.multimesh.buffer.to_byte_array().hex_encode().sha256_text();d["count"]=n.multimesh.instance_count
 return d
func target(n:GeometryInstance3D,i:int,category:String)->void:
 var m:=active_mat(n,i)
 if not m or not (m is ShaderMaterial or m is StandardMaterial3D):return
 var key:="%s:%d"%[n.get_instance_id(),i]
 if target_keys.has(key):assert(target_keys[key]==category);return
 target_keys[key]=category
 targets.append({"node":n,"surface":i,"category":category,"material":m,"node_witness":node_witness(n),"witness":{"node":str(n.get_path()),"scene":scene_owner(n),"surface":i,"category":category,"transform":str(n.global_transform),"mesh":str(mesh_for(n).get_instance_id()),"cast_shadow":n.cast_shadow,"layers":n.layers,"visible":n.is_visible_in_tree(),"visibility_range":[n.visibility_range_begin,n.visibility_range_end],"mat":material_witness(m)}})
func patch_fragment(code:String,output:String)->String:
 var begin:=code.find("void fragment")
 assert(begin>=0)
 var i:=code.find("{",begin);var depth:=1;var j:=i+1
 while j<code.length() and depth>0:
  if code[j]=="{":depth+=1
  elif code[j]=="}":depth-=1
  j+=1
 assert(depth==0 and j>i)
 var prefix:=code.substr(0,j-1);var suffix:=code.substr(j-1)
 var insert:=prefix+output+"\n"+suffix
 var rm:=insert.find("render_mode")
 if rm>=0:
  var end:=insert.find(";",rm);assert(end>rm)
  var extra:=""
  var header:=insert.substr(rm,end-rm)
  if not "unshaded" in header:extra+=",unshaded"
  if not "fog_disabled" in header:extra+=",fog_disabled"
  insert=insert.substr(0,end)+extra+insert.substr(end)
 else:insert=insert.replace("shader_type spatial;","shader_type spatial;\nrender_mode unshaded,fog_disabled;")
 return insert
func marker_output(c:Color)->String:
 return "ALBEDO=vec3(%.8f,%.8f,%.8f); EMISSION=vec3(0.);"%[c.r,c.g,c.b]
func standard_debug(m:StandardMaterial3D,category:String,marker:bool)->Material:
 if not marker:
  var c:=m.duplicate() as StandardMaterial3D;c.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;c.emission_enabled=false;return c
 assert(not m.uv1_triplanar or m.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED)
 assert(m.transparency in [BaseMaterial3D.TRANSPARENCY_DISABLED,BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR,BaseMaterial3D.TRANSPARENCY_ALPHA])
 var mode:="cull_disabled" if m.cull_mode==BaseMaterial3D.CULL_DISABLED else ("cull_front" if m.cull_mode==BaseMaterial3D.CULL_FRONT else "cull_back")
 var sh:=Shader.new()
 var alpha:bool=m.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED
 var tex:bool=m.albedo_texture!=null
 # Matching alpha texture and UV1 transform; opaque surfaces need no alpha.
 var frag:="ALBEDO=marker_rgb;"
 if alpha:
  frag+=("ALPHA=texture(alpha_map,UV*uv_scale+uv_offset).a*alpha_color;" if tex else "ALPHA=alpha_color;")
  if m.vertex_color_use_as_albedo:frag+="ALPHA*=COLOR.a;"
  if m.transparency!=BaseMaterial3D.TRANSPARENCY_ALPHA:frag+="ALPHA_SCISSOR_THRESHOLD=cutoff;"
  if m.alpha_antialiasing_mode!=BaseMaterial3D.ALPHA_ANTIALIASING_OFF:
   assert(tex,"Native alpha-AA texel coordinates require actual albedo texture")
   mode+=","+("alpha_to_coverage_and_one" if m.alpha_antialiasing_mode==BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE_AND_TO_ONE else "alpha_to_coverage")
   frag+="ALPHA_ANTIALIASING_EDGE=%.9f;ALPHA_TEXTURE_COORDINATE=(UV*uv_scale+uv_offset)*vec2(textureSize(alpha_map,0));"%m.alpha_antialiasing_edge
 sh.code="shader_type spatial;render_mode unshaded,fog_disabled,"+mode+";uniform vec3 marker_rgb;uniform sampler2D alpha_map:source_color,filter_linear_mipmap_anisotropic;uniform vec2 uv_scale=vec2(1.);uniform vec2 uv_offset=vec2(0.);uniform float alpha_color=1.;uniform float cutoff=.5;void fragment(){"+frag+"}"
 var q:=ShaderMaterial.new();q.shader=sh
 var color:Color=COLORS[category];q.set_shader_parameter("marker_rgb",Vector3(color.r,color.g,color.b))
 if tex:q.set_shader_parameter("alpha_map",m.albedo_texture)
 q.set_shader_parameter("uv_scale",Vector2(m.uv1_scale.x,m.uv1_scale.y));q.set_shader_parameter("uv_offset",Vector2(m.uv1_offset.x,m.uv1_offset.y));q.set_shader_parameter("alpha_color",m.albedo_color.a);q.set_shader_parameter("cutoff",m.alpha_scissor_threshold)
 return q
func marker_palette(w:Node)->Node3D:
 var cam:=get_viewport().get_camera_3d();var holder:=Node3D.new();holder.name="QAOnlyMarkerPalette";w.add_child(holder);holder.global_transform=cam.global_transform
 marker_world.clear()
 var i:=0
 for category in COLORS:
  var c:Color=COLORS[category];var q:=QuadMesh.new();q.size=Vector2(.026,.026)
  var n:=MeshInstance3D.new();n.mesh=q;n.position=Vector3(-.43+.86*float(i)/float(COLORS.size()-1),.43,-.8);n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var sh:=Shader.new();sh.code="shader_type spatial;render_mode unshaded,fog_disabled,cull_disabled;void fragment(){"+marker_output(c)+"}"
  var m:=ShaderMaterial.new();m.shader=sh;n.material_override=m;holder.add_child(n)
  marker_world.append({"category":category,"world":n.global_position});i+=1
 return holder
func chart(w:Node,out:String,stage:String)->void:
 var camera:=get_viewport().get_camera_3d()
 var holder:=Node3D.new();holder.name="QAOnlyReflectanceChart";w.add_child(holder);holder.global_transform=camera.global_transform
 var chart_sites:Array=[]
 # Back-facing camera plane is physical neutral diffuse geometry; no shadow caster.
 # The chart's two rows are exact same orientation but small spatial offset.
 for row in range(2):
  for i in range(3):
   var val_linear:float=[.18,.5,.9][i]
   var gray_srgb:=Color(val_linear,val_linear,val_linear).linear_to_srgb()
   var n:=MeshInstance3D.new();var q:=QuadMesh.new();q.size=Vector2(.11,.11);n.mesh=q
   n.position=Vector3(-.14+float(i)*.14,.16-float(row)*.14,-.7);n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   var mat:=StandardMaterial3D.new();mat.albedo_color=gray_srgb;mat.roughness=1.;mat.metallic=0.;mat.metallic_specular=0.;mat.cull_mode=BaseMaterial3D.CULL_DISABLED
   if row==0:mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
   n.material_override=mat;holder.add_child(n)
   chart_sites.append({"row":row,"linear":val_linear,"srgb":str(gray_srgb),"world":n.global_position})
 await render_shot(w,out,stage+"-neutral-chart")
 var r:Variant=rows[-1].size;var raster:=Vector2i(r[0],r[1]);var mapped_chart:Array=[]
 for e in chart_sites:
  var mapped:=project_to_raster(camera,e.world,raster);mapped["row"]=e.row;mapped["linear"]=e.linear;mapped["srgb"]=e.srgb;mapped_chart.append(mapped)
 holder.free();report["chart_sites"]=mapped_chart
# Focused causal QA only. R3 previously proved canonical runtime, 12-frame
# original route, and marker calibration. Production files remain unchanged.
func swap(e:Dictionary,mat:Material)->void:
 var n:GeometryInstance3D=e.node;var i:int=e.surface;var m:Material=e.material
 if n.material_override:
  # All surfaces share the same override; save/swap only once.
  for a in standard_saved:
   if a.node==n and a.kind=="override":return
  standard_saved.append({"node":n,"kind":"override","old":n.material_override});n.material_override=mat
 elif n is MeshInstance3D:
  standard_saved.append({"node":n,"kind":"surface","i":i,"old":n.get_surface_override_material(i)});n.set_surface_override_material(i,mat)
 else:
  # MultiMesh transform buffer and original mesh unchanged; temp mesh duplicate only.
  var found:=false
  for a in standard_saved:
   if a.node==n and a.kind=="multimesh":found=true;break
  if not found:
   var old:Mesh=n.multimesh.mesh;standard_saved.append({"node":n,"kind":"multimesh","old":old});n.multimesh.mesh=old.duplicate() as Mesh
  n.multimesh.mesh.surface_set_material(i,mat)
func restore()->void:
 for e in standard_saved:
  var n:GeometryInstance3D=e.node
  match e.kind:
   "override":n.material_override=e.old;assert(n.material_override==e.old)
   "surface":n.set_surface_override_material(e.i,e.old);assert(n.get_surface_override_material(e.i)==e.old)
   "multimesh":n.multimesh.mesh=e.old;assert(n.multimesh.mesh==e.old)
 standard_saved.clear()
func collect_cals(w:Node)->void:
 var garden:Variant=w.garden113r2
 assert(is_instance_valid(garden) and garden.verified_proof.applied and garden.verified_proof.native_selected_count==24)
 var holder:Node3D=garden.source_placement
 assert(is_instance_valid(holder) and holder.is_visible_in_tree() and str(holder.name)=="A112R2PhysicalCourtyardPlants")
 var asked:Array=[Vector2(-.27,11.19),Vector2(-.55,11.73),Vector2(-.37,12.23)]
 var sites:Array=[]
 for e in garden.verified_proof.native_source_receipt.actual_source_root_placements:
  if e.source_id!="calathea-a":continue
  var p:=Vector2(e.local_xz_m[0],e.local_xz_m[1])
  for q in asked:
   if p.distance_to(q)<.00015:
    assert(e.source=="res://assets/generated/plant-a12/calathea_orbifolia_01_a-mid.glb" and e.source_triangles==2360)
    sites.append(e)
 assert(sites.size()==3)
 var foreground:Array=[]
 for suffix in [2,3]:
  var n:=holder.get_node_or_null("calathea-a-0--1-"+str(suffix)) as MultiMeshInstance3D
  assert(n and n.is_visible_in_tree() and n.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
  assert(n.multimesh.instance_count==(2 if suffix==2 else 1))
  for j in range(n.multimesh.mesh.get_surface_count()):
   target(n,j,"cal"+str(suffix))
  foreground.append({"name":str(n.name),"owner":node_witness(n),"materials":targets.filter(func(e):return e.node==n).map(func(e):return e.witness)})
 report["focused_foreground"]={"selection_sha256":garden.verified_proof.source_selection_sha256,"sites":sites,"batches":foreground}
func collect_island(w:Node)->void:
 # Select only actual active courtyard meshes of this genuine scanned species;
 # no forced LOD, visibility change, additional geometry or broad generic owner.
 var exact6_count:=0
 var source_owners:Array=[]
 assert(w.home.dynamic_trees.size()>6)
 var exact6:Node3D=w.home.dynamic_trees[6]
 assert(exact6 and exact6.species=="island_tree_02" and absf(exact6.height-5.5)<.0001 and not exact6.high)
 assert(exact6.global_position.distance_to(Vector3(-78.,-.07,-75.))<.0001 and absf(angle_difference(exact6.rotation.y,11.34))<.0001,"Exact logical #6 root/yaw mismatch")
 for t in w.home.dynamic_trees:
  if str(t.species)!="island_tree_02":continue
  var root:Vector3=t.global_position
  var is_exact6:bool=t==exact6
  if is_exact6:exact6_count+=1
  var active:Array=[]
  for part in [t.near_model,t.mid_model,t.far_model]:
   if part!=null and part.is_visible_in_tree():active.append(part)
  assert(active.size()==1,"Island02 actual LOD owner ambiguous")
  var model:Node3D=active[0]
  var mode:="far" if model==t.far_model else ("near" if model==t.near_model else "mid")
  var slots:Array=[]
  if is_exact6:
   assert(mode=="near" and not t.high and absf(t.height-5.5)<.0001,"#6 exact 6m actual near Eco identity")
   assert(model.scene_file_path=="res://assets/generated/tree-a26/island_tree_02-eco.glb","Wrong exact #6 near source")
  for n in visible_meshes(model):
   for i in range(mesh_for(n).get_surface_count()):
    var m:=active_mat(n,i)
    if mode=="far":
     # Actual card material only, must be registered by A122.
     var registered:=false
     for e in w.tree_light_a122.shaders:
      if e.material==m:registered=true
     for e in w.tree_light_a122.standard:
      if e.material==m:registered=true
     assert(registered,"Unregistered Island02 actual card")
     target(n,i,"island_far_6" if is_exact6 else "island_far_other")
    else:
     assert(m is StandardMaterial3D)
     var tex_name:String=m.albedo_texture.resource_path.get_file() if m.albedo_texture else ""
     var component:="leaf" if tex_name=="a26-shared-9b80d530ea9c61a6c946-alpha.png" else ("branch" if tex_name=="a26-shared-52cb2c660983836249e3-material.jpg" else ("trunk" if tex_name=="a26-shared-2ca2706adc5bde6bc46f-material.jpg" else ""))
     if is_exact6:
      assert(i in [0,1,2] and component==["trunk","leaf","branch"][i],"Exact ECO surface order/albedo identity changed")
      assert(n.global_position.distance_to(Vector3(-78.00194,-.042513,-74.96168))<.0001,"Exact ECO child mesh offset mismatch")
      assert(mesh_for(n).surface_get_array_index_len(i)/3==[21999,51226,35295][i],"Exact ECO primitive triangle count changed")
     var category:=("island6_" if is_exact6 else "island_"+mode+"_")+component
     assert(not component.is_empty(),"Cannot identify exact Island02 source albedo: "+tex_name)
     if component=="leaf":assert(m.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR and absf(m.alpha_scissor_threshold-.34)<.0001)
     target(n,i,category)
    slots.append({"path":str(n.get_path()),"surface":i,"material_name":m.resource_name,"source":scene_owner(n),"category":targets[-1].category})
  assert(not slots.is_empty())
  source_owners.append({"root":str(root),"exact6":is_exact6,"actual_mode":mode,"height_m":t.height,"lod_state":t.state,"slots":slots})
 assert(exact6_count==1,"Missing exact #6 Island02 owner")
 report["actual_island02_owners"]=source_owners
func texture_witness(t:Texture2D)->Dictionary:
 if t==null:return {}
 var img:=t.get_image()
 assert(img!=null and not img.is_empty(),"Texture readback absent")
 var h:=HashingContext.new()
 assert(h.start(HashingContext.HASH_SHA256)==OK and h.update(img.get_data())==OK)
 return {"path":t.resource_path,"resource_id":str(t.get_instance_id()),"sha256_imported_image_bytes":h.finish().hex_encode(),"size":[img.get_width(),img.get_height()],"format":img.get_format(),"mips":img.get_mipmap_count(),"compressed":img.is_compressed()}
func owner_projection()->Dictionary:
 var cam:=get_viewport().get_camera_3d()
 var rect:=cam.get_viewport().get_visible_rect()
 var result:Dictionary={}
 for e in targets:
  var n:GeometryInstance3D=e.node
  var box:AABB=n.get_aabb()
  var lo:=Vector2(1280.,700.);var hi:=Vector2.ZERO;var found:=false
  for i in range(8):
   var p:=n.global_transform*box.get_endpoint(i)
   if cam.is_position_behind(p):
    # Conservative full raster if a box crosses near plane.
    lo=Vector2.ZERO;hi=Vector2(1280.,700.);found=true;break
   var q:Vector2=(cam.unproject_position(p)-rect.position)/rect.size*Vector2(1280.,700.)
   lo=lo.min(q);hi=hi.max(q);found=true
  if found:
   var r:Array=[maxi(0,floori(lo.x)-2),maxi(0,floori(lo.y)-2),mini(1280,ceili(hi.x)+2),mini(700,ceili(hi.y)+2)]
   if r[2]>r[0] and r[3]>r[1]:
    if not result.has(e.category):result[e.category]=[]
    result[e.category].append(r)
 return result
func source_readbacks()->Array:
 var a:Array=[]
 var seen:Dictionary={}
 var texture_cache:Dictionary={}
 for e in targets:
  var m:Material=e.material
  var owner:Dictionary={"category":e.category,"node":str(e.node.get_path()),"surface":e.surface}
  if seen.has(m.get_instance_id()):
   a[int(seen[m.get_instance_id()])].owners.append(owner);continue
  seen[m.get_instance_id()]=a.size()
  var row:=material_witness(m)
  row["owners"]=[owner]
  row["name"]=m.resource_name
  row["category"]=e.category
  var tx:Dictionary={}
  if m is StandardMaterial3D:
   for k in ["albedo_texture","normal_texture","roughness_texture","metallic_texture","ao_texture"]:
    var t:Texture2D=m.get(k)
    if t:
     var id:=str(t.get_instance_id())
     if not texture_cache.has(id):texture_cache[id]=texture_witness(t)
     assert(texture_cache[id].path==t.resource_path)
     tx[k]=texture_cache[id]
    else:tx[k]={}
  elif m is ShaderMaterial:
   for k in uniforms(m):
    if m.get_shader_parameter(k) is Texture2D:
     var t:Texture2D=m.get_shader_parameter(k)
     var id:=str(t.get_instance_id())
     if not texture_cache.has(id):texture_cache[id]=texture_witness(t)
     assert(texture_cache[id].path==t.resource_path)
     tx[k]=texture_cache[id]
  row["textures"]=tx
  a.append(row)
 return a
func snapshot()->Dictionary:
 var res:Array=[]
 for e in targets:
  res.append({"owner":node_witness(e.node),"surface":e.surface,"material":material_witness(active_mat(e.node,e.surface))})
 return {"physical":state_callback.call(),"owners":res}
func assert_restored(before:Dictionary)->void:
 assert(standard_saved.is_empty())
 assert(snapshot()==before,"Actual owner/physical state not restored")
func shader_clone(e:Dictionary,marker:bool)->Material:
 var m:=e.material as ShaderMaterial
 var q:=m.duplicate() as ShaderMaterial
 var sh:=Shader.new()
 var output:=marker_output(COLORS[e.category]) if marker else "ALBEDO=ALBEDO+EMISSION; EMISSION=vec3(0.);"
 sh.code=patch_fragment(m.shader.code,output)
 q.shader=sh
 for k in uniforms(m):
  if m.get_shader_parameter(k)!=null:q.set_shader_parameter(k,m.get_shader_parameter(k))
 return q
func apply_variant(mode:String)->void:
 for e in targets:
  var m:Material=e.material
  if mode=="owner":
   swap(e,shader_clone(e,true) if m is ShaderMaterial else standard_debug(m,e.category,true))
  elif mode=="source-unlit":
   # For cards this is the actual current color texture output, NOT scan albedo.
   swap(e,shader_clone(e,false) if m is ShaderMaterial else standard_debug(m,e.category,false))
  elif m is StandardMaterial3D and not e.category.begins_with("island_far"):
   var q:=m.duplicate() as StandardMaterial3D
   match mode:
    "source-f0":
     if e.category.begins_with("cal"):q.metallic_specular=CAL_SPEC
     elif e.category=="island6_branch":q.metallic_specular=BRANCH_SPEC
     else:continue
     assert(q.metallic==0.)
    "spec-off":
     q.metallic_specular=0.
    "backlight-off":
     if not e.category.ends_with("_leaf"):continue
     assert(m.backlight_enabled);q.backlight_enabled=false
    _:assert(false,"Unknown diagnostic")
   swap(e,q)
func render_shot(w:Node,out:String,tag:String)->void:
 # Runner callback performs measured native settle/capture and returns actual receipt.
 # No independent world launch; no claim of hardware FPS.
 var row:Dictionary=await capture_callback.call(w,out,tag)
 assert(row.size==[1280,700] and row.id==tag and float(row.capture_wall_ms)<=120000.)
 assert(FileAccess.get_sha256(out.path_join(tag+".png"))==row.png_sha256)
 rows.append(row)
func run_gl_focus(w:Node,out:String,stage:String,cap:Callable,physical:Callable)->Dictionary:
 assert(stage in ["clear","overcast"] and DisplayServer.get_name()!="headless")
 assert(cap.is_valid() and physical.is_valid())
 capture_callback=cap;state_callback=physical
 targets.clear();target_keys.clear();rows.clear();report.clear()
 # Actual raw baseline already captured separately by runner before strict gate.
 assert(get_viewport().get_camera_3d().global_position.distance_to(Vector3(-69.44052,1.616868,-77.75))<.0001)
 assert(absf(get_viewport().get_camera_3d().fov-72.)<.0001)
 collect_cals(w);collect_island(w)
 report["source_readbacks"]=source_readbacks()
 report["owner_projection_guard"]=owner_projection()
 var before:=snapshot()
 assert_restored(before)
 report["before"]=before
 checkpoint_gl(out,stage,"source_readback_original_exact")
 await render_shot(w,out,stage+"-original")
 await render_shot(w,out,stage+"-original-a2")
 assert_restored(before)
 checkpoint_gl(out,stage,"A_A2_actual_original")
 # Overcast establishes independently measured same-exposure owner response;
 # causal source F0/spec/backlight interventions are restricted to clear.
 var modes:Array=["owner","source-unlit","source-f0","spec-off","backlight-off"] if stage=="clear" else ["owner"]
 for mode in modes:
  apply_variant(mode)
  checkpoint_gl(out,stage,mode+"_pending_capture_and_restore")
  var palette:Node3D
  if mode=="owner":palette=marker_palette(w)
  await render_shot(w,out,stage+"-"+mode)
  if is_instance_valid(palette):
   var coords:Array=[]
   for e in marker_world:
    var mapped:=project_to_raster(get_viewport().get_camera_3d(),e.world,Vector2i(1280,700));mapped["category"]=e.category;coords.append(mapped)
   report["palette_sites"]=coords
   palette.free();marker_world.clear()
  restore();assert_restored(before)
  checkpoint_gl(out,stage,mode+"_actual_capture_exact_restored")
 await chart(w,out,stage)
 assert_restored(before)
 await render_shot(w,out,stage+"-restored")
 assert_restored(before)
 report["marker_limitations"]="Interior eroded, calibrated RGB against unchanged-depth source geometry; thin leaves may lack interior pixels. AABB guard is not an ownership mask."
 report["visual_acceptance_not_claimed"]=true
 checkpoint_gl(out,stage,"actual_stage_complete_diagnostic_only")
 return report.duplicate(true)
func checkpoint_gl(out:String,stage:String,status:String)->void:
 report["partial_status"]=status
 report["rows"]=rows.duplicate(true)
 report["restored_exact_resource_and_physical_state"]=standard_saved.is_empty() and not "pending" in status
 var f:=FileAccess.open(out.path_join(stage+"-vegetation-gl-partial.json"),FileAccess.WRITE);assert(f)
 f.store_string(JSON.stringify(report,"\t"));f.flush();f.close()
