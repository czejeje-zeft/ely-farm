extends "res://a151_grass_r5_runtime_qa.gd"
# QA only. Every surface mutation after the exact inherited wet scene is temporary.
# Exactly five native frames: initial, film-only, full, source-ID, restored.
const COLORS={"lawn":Color(1.,0.,1.),"terrain":Color(1.,1.,0.),"paver":Color(1.,0.,0.),"near_leaf":Color(0.,1.,1.),"near_wood":Color(0.,0.,1.),"far_tree":Color(1.,.4,0.),"calathea":Color(.5,0.,1.),"a57_base":Color(0.,1.,0.),"a57_near":Color(.2,.7,1.),"a57_mid":Color(1.,.2,.6),"pool0":Color(.2,.2,1.),"pool1":Color(.2,1.,.2),"pool2":Color(1.,.2,.2),"pool3":Color(.9,.8,.2),"foreground_c2":Color(.65,.45,.85),"foreground_c3":Color(.45,.85,.65)}
var shader_saved:Array[Dictionary]=[]
var standard_saved:Array[Dictionary]=[]
var terrain_saved:Dictionary={}
var wet_saved:Array[Dictionary]=[]
var stone_saved:Array[Dictionary]=[]
var targets:Array[Dictionary]=[]
var target_keys:Dictionary={}
var mat_seen:Dictionary={}
var wet_before:Dictionary={}
var marker_world:Array=[]
var focused_baseline_read:Dictionary={}
func raw_shot(w:Node,out:String,tag:String)->void:
 await super.render_shot(w,out,tag)
 assert(float(rows[-1].six_frames_ms)<=60000.,"Native candidate per-shot 60s bound exceeded")
func render_shot(w:Node,out:String,tag:String)->void:
 if tag in ["grass-2m-candidate-B","grass-6m-candidate-B"]:
  await dry_candidate_pair(w,out,"2m" if "2m" in tag else "6m")
 elif tag=="wet-combined-B":
  await raw_shot(w,out,"rain-6m-local-dry")
# Camera3D unproject_position is in logical viewport coordinates. The
# native image is physical raster; canvas_items/expand may resize them.
# Require actual aspect agreement, positive extent, and in-frustum bounds.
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
  for k in ["albedo_color","albedo_texture","normal_enabled","normal_texture","normal_scale","roughness","roughness_texture","metallic","metallic_specular","metallic_texture","ao_enabled","ao_texture","backlight_enabled","backlight","emission_enabled","emission","emission_energy_multiplier","transparency","alpha_scissor_threshold","alpha_antialiasing_mode","alpha_antialiasing_edge","shading_mode","cull_mode","uv1_scale","uv1_offset","uv1_triplanar","texture_filter"]:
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
func owner_collection(w:Node)->void:
 # Exact lawn material owners from the registered A150/A145 source adapter.
 for r in w.grass_a150.rows:
  var m:ShaderMaterial=r.material
  targets.append({"node":null,"surface":-1,"category":"lawn","material":m,"witness":{"node":"grass_a150.rows registered material","key":r.key,"multimesh":str(r.owner.get_instance_id()),"visible_instance_count":r.owner.visible_instance_count,"category":"lawn","mat":material_witness(m)}})
 # A60 actual 19 physical paver variants.
 assert(w.stone60.stone_count==19 and w.stone60.collider_count==19)
 for n in visible_meshes(w.stone60):
  for i in range(mesh_for(n).get_surface_count()):target(n,i,"paver")
 # Actual A26 active near/mid visual owners; never mark shadow-only proxy.
 for tree in w.home.dynamic_trees:
  for branch in [tree.near_model,tree.mid_model]:
   if not is_instance_valid(branch) or not branch.is_visible_in_tree():continue
   for n in visible_meshes(branch):
    for i in range(mesh_for(n).get_surface_count()):
     var m:=active_mat(n,i)
     if m is StandardMaterial3D:target(n,i,"near_wood" if m.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED else "near_leaf")
 # Exact active world-stream near mesh owners, distinct from private courtyard trees.
 for key in w.trees86.active:
  var rec:Dictionary=w.trees86.active[key]
  if not is_instance_valid(rec.node) or not rec.node.is_visible_in_tree():continue
  for n in visible_meshes(rec.node):
   for i in range(mesh_for(n).get_surface_count()):
    var m:=active_mat(n,i)
    if m is StandardMaterial3D:target(n,i,"near_wood" if m.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED else "near_leaf")
 # A122 is ACTIVE, not the historical unshaded far-card implementation.
 assert(w.tree_light_a122.proof().actual_material_slots==44)
 for e in w.tree_light_a122.shaders:
  var m:ShaderMaterial=e.material
  targets.append({"node":null,"surface":-1,"category":"far_tree","material":m,"witness":{"node":"tree_light_a122.shaders "+str(e.family),"category":"far_tree","mat":material_witness(m)}})
 for e in w.tree_light_a122.standard:
  var m:ShaderMaterial=e.material
  targets.append({"node":e.node,"surface":-1,"category":"far_tree","material":m,"witness":{"node":str(e.node.get_path()),"category":"far_tree","family":e.family,"mat":material_witness(m)}})
 # A58 source-preserving batches; their retained original records identify Calathea,
 # not guesses based on screen color. Only exact original resource path accepted.
 var cal_meshes:Dictionary={}
 for k in w.garden60.groups:
  for e in w.garden60.groups[k]:
   if "calathea_orbifolia" in scene_owner(e.node).to_lower():cal_meshes[e.mesh.get_instance_id()]=true
 for n in visible_meshes(w.home.garden):
  if not cal_meshes.has(mesh_for(n).get_instance_id()) and not "calathea_orbifolia" in scene_owner(n).to_lower():continue
  for i in range(mesh_for(n).get_surface_count()):target(n,i,"calathea")
 assert(not targets.is_empty())
 var counts:Dictionary={}
 for e in targets:counts[e.category]=int(counts.get(e.category,0))+1
 for k in ["lawn","paver","near_leaf","near_wood","far_tree","calathea"]:assert(int(counts.get(k,0))>0,"Missing exact owner "+k)
 report["wet_owner_source_counts"]=counts
 report["wet_actual_owner_materials"]=targets.map(func(e):return e.witness)
func light_state(w:Node)->Dictionary:
 var env:Environment=w.geometry.world_environment
 var sun:DirectionalLight3D=w.geometry.sun
 var d:Dictionary={"sample":w.simulation_climate.sample(),"clock":w.simulation_climate.clock.state(),"camera":str(get_viewport().get_camera_3d().global_transform),"sun":{},"environment":{},"tree_a122":w.tree_light_a122.proof(),"facade":w.home.house.facade_a55_proof(),"fixtures":w.lights_a55.fixture_count,"moisture":w.moisture.state()}
 for k in ["light_energy","light_color","light_specular","shadow_enabled","directional_shadow_max_distance","light_angular_distance","global_transform"]:d.sun[k]=val(sun.get(k))
 for k in ["ambient_light_source","ambient_light_energy","ambient_light_color","ambient_light_sky_contribution","reflected_light_source","tonemap_mode","tonemap_exposure","tonemap_white","fog_enabled","fog_density","fog_light_color","volumetric_fog_enabled","volumetric_fog_density","ssao_enabled","ssil_enabled","adjustment_enabled","adjustment_brightness","adjustment_contrast","adjustment_saturation"]:d.environment[k]=val(env.get(k))
 var sky:Variant=w.climate_director.sky_shader
 if sky is ShaderMaterial:d["sky"]=material_witness(sky)
 else:d["sky"]=val(sky)
 d["photo_enabled"]=w.climate_director.get("celestial_binding110").get("photo_enabled")
 return d
func discover_wet(w:Node)->void:
 # Only actual courtyard/terrain/registered grass surface wetness, not rain particles,
 # sky, weather state, puddle ponding, fog or arbitrary shared environment.
 var candidates:Array[Material]=[]
 var tile:=w.terrain_a151.tile as MeshInstance3D
 candidates.append(tile.get_active_material(0))
 for m in w.geometry.terrain_materials:candidates.append(m)
 if w.home.ground_wet:candidates.append(w.home.ground_wet)
 if w.home.grass_field:
  for k in w.home.grass_field.batches:
   var m:=w.home.grass_field.batches[k].mesh.surface_get_material(0) as ShaderMaterial
   if m:candidates.append(m)
 for root in [w.ground57,w.micro60]:
  for n in visible_meshes(root):
   for i in range(mesh_for(n).get_surface_count()):
    var m:=active_mat(n,i)
    if m:candidates.append(m)
 for r in w.grass_a150.rows:candidates.append(r.material)
 for n in visible_meshes(w.home.garden):
  for i in range(mesh_for(n).get_surface_count()):
   var m:=active_mat(n,i)
   if m:candidates.append(m)
 for m in candidates:
  if not m is ShaderMaterial or mat_seen.has(m.get_instance_id()):continue
  mat_seen[m.get_instance_id()]=true
  if "puddle" in m.shader.resource_path.to_lower() or "water" in m.shader.resource_path.to_lower():continue
  var u:=uniforms(m)
  for k in ["wetness","surface_wetness"]:
   if u.has(k) and u[k] is float:
    wet_saved.append({"material":m,"key":k,"value":u[k]})
 for m in w.home.wet_stone_materials:
  assert(m is StandardMaterial3D)
  var dry:Dictionary=w.home.wet_stone_materials[m]
  stone_saved.append({"material":m,"dry":dry.duplicate(),"before":[m.albedo_color,m.roughness,m.metallic_specular]})
 assert(wet_saved.size()>=5 and stone_saved.size()>=1)
 report["wet_surface_params_before"]=wet_saved.map(func(e):return {"shader":e.material.shader.resource_path,"material":str(e.material.get_instance_id()),"param":e.key,"value":e.value})
 report["wet_stone_before"]=stone_saved.map(func(e):return {"material":str(e.material.get_instance_id()),"dry":val(e.dry),"actual":val(e.before)})
func wetness_toggle(w:Node,zero:bool)->void:
 for e in wet_saved:e.material.set_shader_parameter(e.key,0. if zero else e.value)
 for e in stone_saved:
  var m:StandardMaterial3D=e.material
  if zero:m.albedo_color=e.dry.color;m.roughness=e.dry.rough;m.metallic_specular=e.dry.specular
  else:m.albedo_color=e.before[0];m.roughness=e.before[1];m.metallic_specular=e.before[2]
 assert(w.terrain_a151.native.apply_source_wetness(get_viewport().get_camera_3d()))
 for e in wet_saved:assert(is_equal_approx(float(e.material.get_shader_parameter(e.key)),0. if zero else e.value))
 for e in stone_saved:
  var m:StandardMaterial3D=e.material
  var expected:Array=[e.dry.color,e.dry.rough,e.dry.specular] if zero else e.before
  assert(m.albedo_color==expected[0] and is_equal_approx(m.roughness,expected[1]) and is_equal_approx(m.metallic_specular,expected[2]))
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
func shader_debug(m:ShaderMaterial,category:String,marker:bool)->void:
 for e in shader_saved:
  if e.material==m:assert(e.category==category);return
 var props:=uniforms(m);var old:=m.shader
 var out:=marker_output(COLORS[category])+(" ALPHA=1.;" if category.begins_with("pool") else "") if marker else ("ALBEDO=ALBEDO+EMISSION; EMISSION=vec3(0.);" if category=="far_tree" else "EMISSION=vec3(0.);")
 var sh:=Shader.new();sh.code=patch_fragment(old.code,out)
 shader_saved.append({"material":m,"shader":old,"params":props,"category":category})
 m.shader=sh
 for k in props:
  if props[k]!=null:m.set_shader_parameter(k,props[k])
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
 sh.code="shader_type spatial;render_mode unshaded,fog_disabled,"+mode+";uniform vec3 marker_rgb;uniform sampler2D alpha_map:source_color,filter_linear_mipmap_anisotropic;uniform vec2 uv_scale=vec2(1.);uniform vec2 uv_offset=vec2(0.);uniform float alpha_color=1.;uniform float cutoff=.5;void fragment(){"+frag+"}"
 var q:=ShaderMaterial.new();q.shader=sh
 var color:Color=COLORS[category];q.set_shader_parameter("marker_rgb",Vector3(color.r,color.g,color.b))
 if tex:q.set_shader_parameter("alpha_map",m.albedo_texture)
 q.set_shader_parameter("uv_scale",Vector2(m.uv1_scale.x,m.uv1_scale.y));q.set_shader_parameter("uv_offset",Vector2(m.uv1_offset.x,m.uv1_offset.y));q.set_shader_parameter("alpha_color",m.albedo_color.a);q.set_shader_parameter("cutoff",m.alpha_scissor_threshold)
 return q
func set_standard(e:Dictionary,marker:bool)->void:
 var n:GeometryInstance3D=e.node;var i:int=e.surface;var m:StandardMaterial3D=e.material
 var mat:=standard_debug(m,e.category,marker)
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
func terrain_debug(w:Node,marker:bool)->void:
 var tm:Variant=w.terrain_a151.native.terrain.material
 var old:Shader=tm.get_shader_override();assert(old!=null)
 var saved:Dictionary={}
 for u in old.get_shader_uniform_list():
  if not str(u.name).begins_with("_"):saved[u.name]=tm.get_shader_param(u.name)
 terrain_saved={"owner":tm,"shader":old,"params":saved}
 var sh:=Shader.new();sh.code=patch_fragment(old.code,marker_output(COLORS.terrain) if marker else "EMISSION=vec3(0.);")
 tm.set_shader_override(sh)
 for k in saved:
  if saved[k]!=null:tm.set_shader_param(k,saved[k])
func restore_debug()->void:
 if not terrain_saved.is_empty():
  var tm:Variant=terrain_saved.owner;tm.set_shader_override(terrain_saved.shader)
  for k in terrain_saved.params:
   if terrain_saved.params[k]!=null:tm.set_shader_param(k,terrain_saved.params[k])
  assert(tm.get_shader_override()==terrain_saved.shader)
  for k in terrain_saved.params:assert(tm.get_shader_param(k)==terrain_saved.params[k])
  terrain_saved.clear()
 for e in standard_saved:
  var n:GeometryInstance3D=e.node
  match e.kind:
   "override":n.material_override=e.old;assert(n.material_override==e.old)
   "surface":n.set_surface_override_material(e.i,e.old);assert(n.get_surface_override_material(e.i)==e.old)
   "multimesh":n.multimesh.mesh=e.old;assert(n.multimesh.mesh==e.old)
 standard_saved.clear()
 for e in shader_saved:
  var m:ShaderMaterial=e.material;m.shader=e.shader
  for k in e.params:
   if e.params[k]!=null:m.set_shader_parameter(k,e.params[k])
  assert(m.shader==e.shader and uniforms(m)==e.params)
 shader_saved.clear()
func debug_pass(w:Node,out:String,marker:bool)->void:
 for e in targets:
  if e.material is ShaderMaterial:shader_debug(e.material,e.category,marker)
  else:set_standard(e,marker)
 terrain_debug(w,marker)
 var palette:Node3D
 if marker:palette=marker_palette(w)
 await render_shot(w,out,"wet-owner-id" if marker else "wet-unlit-source")
 if is_instance_valid(palette):
  var r:Variant=rows[-1].size;var raster:=Vector2i(r[0],r[1]);var coords:Array=[]
  for e in marker_world:
   var mapped:=project_to_raster(get_viewport().get_camera_3d(),e.world,raster);mapped["category"]=e.category;coords.append(mapped)
  report["wet_marker_palette_sites"]=coords
  marker_world.clear();palette.free()
 restore_debug()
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
func chart(w:Node,out:String)->void:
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
 await render_shot(w,out,"wet-neutral-chart")
 var r:Variant=rows[-1].size;var raster:=Vector2i(r[0],r[1]);var mapped_chart:Array=[]
 for e in chart_sites:
  var mapped:=project_to_raster(camera,e.world,raster);mapped["row"]=e.row;mapped["linear"]=e.linear;mapped["srgb"]=e.srgb;mapped_chart.append(mapped)
 holder.free();report["wet_chart_sites"]=mapped_chart
# Focused causal QA only. R3 previously proved canonical runtime, 12-frame
# original route, and marker calibration. Production files remain unchanged.
func exact_extra_owners(w:Node)->void:
 var surfaces:Array=[w.terrain_a151.a57,w.micro60.near_node,w.micro60.medium_node]
 for i in range(3):
  var n:MeshInstance3D=surfaces[i]
  assert(n.is_visible_in_tree() and n.material_override!=null)
  target(n,0,["a57_base","a57_near","a57_mid"][i])
 assert(w.home.puddles.size()==4 and w.home.water_materials.size()==4)
 for i in range(4):
  var n:MeshInstance3D=w.home.puddles[i]
  assert(n.mesh is PlaneMesh and n.material_override==w.home.water_materials[i])
  assert((n.material_override as ShaderMaterial).shader.resource_path=="res://planar_puddle_a29.gdshader")
  target(n,0,"pool"+str(i))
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
   target(n,j,"foreground_c"+str(suffix))
  foreground.append({"name":str(n.name),"owner":node_witness(n),"materials":targets.filter(func(e):return e.node==n).map(func(e):return e.witness)})
 report["focused_foreground"]={"selection_sha256":garden.verified_proof.source_selection_sha256,"sites":sites,"batches":foreground}
func exact_surface(w:Node,replay:Script)->Dictionary:
 var r:Dictionary=replay.surface_readback(w);assert(r.ok)
 return r
func await_real_micro(w:Node,target_wet:float)->Dictionary:
 var m:Variant=w.micro60
 assert(m.can_process() and m.is_processing(),"A59 process disabled in staged QA")
 var before:Array=[m.base_mat.get_shader_parameter("surface_wetness"),m.near_mat.get_shader_parameter("surface_wetness"),m.medium_mat.get_shader_parameter("surface_wetness")]
 assert(is_equal_approx(float(before[0]),target_wet))
 var start:=Time.get_ticks_usec()
 var timer:float=m.timer
 var wraps:=0
 var receipts:Array=[]
 for i in range(90):
  await get_tree().process_frame
  var now:float=m.timer
  var dt:float=m.get_process_delta_time()
  var near:float=m.near_mat.get_shader_parameter("surface_wetness")
  var mid:float=m.medium_mat.get_shader_parameter("surface_wetness")
  if now<timer or (now==0. and timer+dt>=.18):wraps+=1
  receipts.append({"prev":timer,"timer":now,"delta":dt,"base":m.base_mat.get_shader_parameter("surface_wetness"),"near":near,"mid":mid})
  if wraps>0 and is_equal_approx(near,target_wet) and is_equal_approx(mid,target_wet):
   return {"before":before,"expected":target_wet,"process_timer_wraps":wraps,"frames":receipts,"elapsed_ms":float(Time.get_ticks_usec()-start)/1000.}
  timer=now
  assert(Time.get_ticks_usec()-start<30000000,"genuine A59 process timer failed")
 assert(false,"genuine A59 timer convergence not observed")
 return {}
func pool_projection(w:Node)->Array:
 var cam:=get_viewport().get_camera_3d()
 var rect:Rect2=cam.get_viewport().get_visible_rect()
 var out:Array=[]
 for i in range(4):
  var n:MeshInstance3D=w.home.puddles[i];var size:Vector2=(n.mesh as PlaneMesh).size
  var projected:Array=[]
  for x in [-.5,.5]:
   for z in [-.5,.5]:
    var point:=n.global_transform*Vector3(x*size.x,0.,z*size.y)
    var behind:=cam.is_position_behind(point)
    var q:=Vector2.ZERO if behind else (cam.unproject_position(point)-rect.position)/rect.size
    projected.append({"world":str(point),"behind":behind,"normalized":[q.x,q.y] if not behind else []})
  out.append({"id":"pool"+str(i),"size":[size.x,size.y],"world_y":n.global_position.y,"corners":projected})
 return out
func capture_focused(w:Node,out:String,tag:String,replay:Script)->void:
 var before:=exact_surface(w,replay)
 await render_shot(w,out,tag)
 var after:=exact_surface(w,replay)
 assert(before==after,"actual material/pool states changed during capture "+tag)
 report["focused_surface_reads"][tag]={"before":before,"after":after}
func focused_mask(w:Node,out:String)->void:
 for e in targets:
  if e.material is ShaderMaterial:shader_debug(e.material,e.category,true)
  else:set_standard(e,true)
 terrain_debug(w,true)
 var palette:=marker_palette(w)
 await render_shot(w,out,"focused-owner-mask")
 var r:Variant=rows[-1].size;var raster:=Vector2i(r[0],r[1]);var coords:Array=[]
 for e in marker_world:
  var mapped:=project_to_raster(get_viewport().get_camera_3d(),e.world,raster);mapped["category"]=e.category;coords.append(mapped)
 report["focused_palette"]=coords
 marker_world.clear();palette.free()
 restore_debug()
# A57/A60 candidate is stage-only. Never invoke production adapter gate with
# the candidate shader bound, because canonical source sha must remain exact.
func candidate_material(w:Node,saturation:float)->Dictionary:
 var shader:=load("res://courtyard_wet_film_candidate.gdshader") as Shader
 assert(shader and shader.code.sha256_text()=="2ad8086c7540f1a5096a82a40e7874ed4b4be7ad988418ed9f954b6fceefe37f")
 var old:Array=[]
 for m in [w.micro60.base_mat,w.micro60.near_mat,w.micro60.medium_mat]:
  assert(m.shader.code.sha256_text()=="320311a4a2270863a47a30eca970697493243045910d6da639c27d3c80f931f7")
  var props:=uniforms(m)
  assert(absf(float(props.surface_wetness)-saturation)<.000001)
  old.append({"material":m,"shader":m.shader,"params":props,"before":material_witness(m)})
  m.shader=shader
  for k in props:
   if props[k]!=null:m.set_shader_parameter(k,props[k])
  assert(uniforms(m)==props)
 var stone:StandardMaterial3D=w.stone60.stone_mat
 assert(stone and w.home.wet_stone_materials.has(stone) and w.stone60.stone_count==19 and w.stone60.collider_count==19)
 var d:Dictionary=w.home.wet_stone_materials[stone]
 var before:=material_witness(stone)
 var old_rough:float=stone.roughness;var old_spec:float=stone.metallic_specular
 var expected_albedo:Color=(d.color as Color).lerp((d.color as Color)*Color(.69,.68,.66,1.),saturation)
 assert(stone.albedo_color==expected_albedo)
 # Rough aggregate remains rough after saturation; actual roughness/normal/AO
 # source textures are retained. Existing dry dielectric specular unchanged.
 stone.roughness=lerpf(d.rough,d.rough*.90,saturation)
 stone.metallic_specular=d.specular
 var after:=material_witness(stone)
 assert(before.albedo_color==after.albedo_color and after.roughness==stone.roughness and after.metallic_specular==stone.metallic_specular)
 for k in before:
  if k not in ["roughness","metallic_specular"]:assert(before[k]==after[k],"candidate changed A60 property "+k)
 return {"old":old,"stone":stone,"rough":old_rough,"spec":old_spec,"stone_before":before,"stone_candidate":after,"shader_sha256":shader.code.sha256_text()}
func candidate_receipt(bound:Dictionary,w:Node)->Dictionary:
 var r:Array=[]
 for e in bound.old:
  assert(e.material.shader.code.sha256_text()==bound.shader_sha256 and uniforms(e.material)==e.params)
  r.append({"prior":e.before,"candidate":material_witness(e.material)})
 assert(material_witness(bound.stone)==bound.stone_candidate)
 return {"ground":r,"stone_before":bound.stone_before,"stone_candidate":bound.stone_candidate,"geometry":w.terrain_a151.geometry_receipt(),"grass":w.grass_a150.fixed_receipt(),"wet_clock":w.simulation_climate.clock.state()}
func rollback_candidate(bound:Dictionary)->void:
 for e in bound.old:
  var m:ShaderMaterial=e.material;m.shader=e.shader
  for k in e.params:
   if e.params[k]!=null:m.set_shader_parameter(k,e.params[k])
  assert(m.shader==e.shader and uniforms(m)==e.params and material_witness(m)==e.before)
 var stone:StandardMaterial3D=bound.stone
 stone.roughness=bound.rough;stone.metallic_specular=bound.spec
 assert(material_witness(stone)==bound.stone_before)
func dry_candidate_pair(w:Node,out:String,distance:String)->void:
 var replay:Script=load("res://wet_history_replay_a151r4.gd")
 var original:=exact_surface(w,replay)
 assert(original.a57.all(func(e):return e.surface_wetness==0.))
 assert(original.local_live_moisture.saturation==0. and original.local_live_moisture.ponding==0.)
 var state:=light_state(w);var geom:Dictionary=w.terrain_a151.geometry_receipt();var grass:Dictionary=w.grass_a150.fixed_receipt()
 var tag:="day-"+distance
 await raw_shot(w,out,tag+"-original")
 var patch:=candidate_material(w,0.)
 var receipt:=candidate_receipt(patch,w)
 await raw_shot(w,out,tag+"-candidate")
 assert(receipt==candidate_receipt(patch,w) and light_state(w)==state and w.terrain_a151.geometry_receipt()==geom and w.grass_a150.fixed_receipt()==grass)
 rollback_candidate(patch);assert(exact_surface(w,replay)==original)
 await raw_shot(w,out,tag+"-restored")
 assert(exact_surface(w,replay)==original and light_state(w)==state and w.terrain_a151.geometry_receipt()==geom and w.grass_a150.fixed_receipt()==grass)
 if not report.has("candidate_day"):report["candidate_day"]={}
 report.candidate_day[distance]={"original":original,"candidate":receipt,"restored":exact_surface(w,replay),"light":state}
func owner_reset()->void:
 targets.clear();target_keys.clear();mat_seen.clear();wet_saved.clear();stone_saved.clear()
 assert(shader_saved.is_empty() and standard_saved.is_empty() and terrain_saved.is_empty())
func exact_mask_pair(w:Node,out:String,tag:String)->Array:
 for e in targets:
  if e.material is ShaderMaterial:shader_debug(e.material,e.category,true)
  else:set_standard(e,true)
 terrain_debug(w,true)
 var palette:=marker_palette(w)
 await raw_shot(w,out,tag)
 var r:Variant=rows[-1].size;var raster:=Vector2i(r[0],r[1]);var coords:Array=[]
 for e in marker_world:
  var mapped:=project_to_raster(get_viewport().get_camera_3d(),e.world,raster);mapped["category"]=e.category;coords.append(mapped)
 marker_world.clear();palette.free();restore_debug()
 return coords
func source_root_gate(w:Node)->Dictionary:
 var roots:Dictionary=w.grass_a150.root_world_receipt();assert(roots.ok)
 var err:=0.;var hits:=0
 for r in roots.cpu_interpolation_samples:
  var p:=Vector3(r.world_xz[0],r.physical_height,r.world_xz[1])
  var q:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.5,p-Vector3.UP*.5);q.exclude=[w.player.get_rid()]
  var hit:Dictionary=w.get_world_3d().direct_space_state.intersect_ray(q)
  if not hit.is_empty() and hit.collider is Node and hit.collider.get_parent()==w.ground57.mesh_node:
   hits+=1;err=maxf(err,absf(hit.position.y-p.y))
 assert(hits>=12 and err<=.0005)
 return {"hits":hits,"max_height_error_m":err}
func wait_reflection_live(w:Node)->Dictionary:
 var reflection:Variant=w.home.reflection;assert(reflection.can_process() and reflection.active and reflection.is_processing())
 var before:int=reflection.updates;var start:=Time.get_ticks_usec()
 for i in range(90):
  await get_tree().process_frame
  if reflection.updates>before:break
  assert(Time.get_ticks_usec()-start<30000000)
 assert(reflection.updates>before)
 await RenderingServer.frame_post_draw
 return {"before":before,"after":reflection.updates,"active":reflection.active,"interval":reflection.interval,"camera":str(reflection.reflected_camera.global_transform),"source_camera":str(reflection.source_camera.global_transform),"view_size":[reflection.view.size.x,reflection.view.size.y]}
func historical_pair(w:Node,out:String,distance:String,replay:Script,fine:Variant)->void:
 owner_reset()
 var tag:="rain-"+distance
 var initial:=exact_surface(w,replay);var before:=light_state(w);var geom:Dictionary=w.terrain_a151.geometry_receipt();var grass:Dictionary=w.grass_a150.fixed_receipt()
 assert(initial.a57.all(func(e):return e.surface_wetness==0.) and w.moisture.state().saturation==0.)
 owner_collection(w);exact_extra_owners(w);discover_wet(w)
 var root_before:=source_root_gate(w)
 var actual_owner_materials:Array=targets.map(func(e):return e.witness)
 var pool_states:Array=[]
 for i in range(4):pool_states.append({"node":w.home.puddles[i],"visible":w.home.puddles[i].visible,"material":w.home.water_materials[i],"wetness":w.home.water_materials[i].get_shader_parameter("wetness")})
 var reflection:Variant=w.home.reflection
 var refl_old:Dictionary={"active":reflection.active,"camera":reflection.source_camera,"updates":reflection.updates,"elapsed":reflection.elapsed,"mode":reflection.view.render_target_update_mode,"pose":reflection.reflected_camera.global_transform,"fov":reflection.reflected_camera.fov,"near":reflection.reflected_camera.near,"far":reflection.reflected_camera.far,"aspect":reflection.reflected_camera.keep_aspect}
 w.home.apply_wet(fine,get_viewport().get_camera_3d())
 assert(w.home.puddles.all(func(n):return n.visible) and reflection.active)
 var wet_timer:Dictionary=await await_real_micro(w,fine.saturation)
 var refl:Dictionary=await wait_reflection_live(w)
 var full:=exact_surface(w,replay)
 await raw_shot(w,out,tag+"-original")
 assert(exact_surface(w,replay)==full and light_state(w)==before)
 var patch:=candidate_material(w,fine.saturation)
 var candidate_before:=candidate_receipt(patch,w)
 await raw_shot(w,out,tag+"-candidate")
 assert(candidate_receipt(patch,w)==candidate_before and light_state(w)==before and w.terrain_a151.geometry_receipt()==geom and w.grass_a150.fixed_receipt()==grass)
 rollback_candidate(patch)
 assert(exact_surface(w,replay)==full)
 var palette:=await exact_mask_pair(w,out,tag+"-owner")
 assert(exact_surface(w,replay)==full)
 # Restore real initial local surface state via original parameters, wait A59 timer.
 for e in wet_saved:
  if e.material==w.micro60.near_mat or e.material==w.micro60.medium_mat:continue
  e.material.set_shader_parameter(e.key,e.value)
 for e in stone_saved:
  e.material.albedo_color=e.before[0];e.material.roughness=e.before[1];e.material.metallic_specular=e.before[2]
 for e in pool_states:e.node.visible=e.visible;e.material.set_shader_parameter("wetness",e.wetness)
 reflection.active=refl_old.active;reflection.source_camera=refl_old.camera;reflection.view.render_target_update_mode=refl_old.mode
 reflection.reflected_camera.global_transform=refl_old.pose;reflection.reflected_camera.fov=refl_old.fov;reflection.reflected_camera.near=refl_old.near;reflection.reflected_camera.far=refl_old.far;reflection.reflected_camera.keep_aspect=refl_old.aspect
 var dry_timer:Dictionary=await await_real_micro(w,float(initial.a57[0].surface_wetness))
 reflection.elapsed=refl_old.elapsed;reflection.updates=refl_old.updates
 assert(exact_surface(w,replay)==initial and light_state(w)==before and w.terrain_a151.geometry_receipt()==geom and w.grass_a150.fixed_receipt()==grass)
 for e in targets:
  assert(material_witness(e.material)==e.witness.mat)
  if e.has("node_witness"):assert(node_witness(e.node)==e.node_witness)
 var root_after:=source_root_gate(w)
 await raw_shot(w,out,tag+"-restored")
 assert(exact_surface(w,replay)==initial and light_state(w)==before and w.terrain_a151.geometry_receipt()==geom and w.grass_a150.fixed_receipt()==grass)
 if not report.has("candidate_rain"):report["candidate_rain"]={}
 report.candidate_rain[distance]={"initial":initial,"historical_original":full,"candidate":candidate_before,"restored":exact_surface(w,replay),"light":before,"palette":palette,"owner_materials":actual_owner_materials,"wet_timer":wet_timer,"dry_timer":dry_timer,"reflection":refl,"root_before":root_before,"root_after":root_after}
func camera_at(w:Node,distance:float)->void:
 var cam:=get_viewport().get_camera_3d();var target:=Vector3(-75.25,.116868,-77.75)
 cam.global_position=target+Vector3(sqrt(distance*distance-2.25),1.5,0.)
 cam.look_at(target,Vector3.UP)
 w.lawn_a54.refresh(true);w.stream_a54.refresh(true);w.micro60.refresh(true);w.gm66.refresh(true);w.gravel66.refresh(true);w.trees86.refresh(true)
 await get_tree().physics_frame
func actual_wet_weather(w:Node,out:String)->void:
 await super.actual_wet_weather(w,out)
 assert(rows.size()==7 and report.actual_wet_weather.stamp==1809183600.0)
 assert(is_equal_approx(float(report.actual_wet_weather.canonical_wetness),.393469340287367))
 var cam:=get_viewport().get_camera_3d();var pose:=cam.global_transform
 assert(cam.global_position.distance_to(Vector3(-69.44052,1.616868,-77.75))<.0001)
 var replay:Script=load("res://wet_history_replay_a151r4.gd")
 var live:Dictionary=w.moisture.state()
 var history:Dictionary=replay.replay(w.simulation_climate.history,float(report.actual_wet_weather.stamp),w.simulation_climate.seed_value,1.,12)
 var coarse:Dictionary=replay.replay(w.simulation_climate.history,float(report.actual_wet_weather.stamp),w.simulation_climate.seed_value,60.,12)
 assert(history.ok and coarse.ok and w.moisture.state()==live)
 var fine:Variant=history.witness
 assert(absf(fine.saturation-coarse.witness.saturation)<.005 and absf(fine.ponding-coarse.witness.ponding)<.01)
 report["candidate_history"]={"fine":history.receipt,"coarse":coarse.receipt}
 await historical_pair(w,out,"6m",replay,fine)
 await camera_at(w,2.)
 await raw_shot(w,out,"rain-2m-local-dry")
 await historical_pair(w,out,"2m",replay,fine)
 await camera_at(w,6.)
 assert(cam.global_transform==pose and w.moisture.state()==live)
 assert(rows.size()==16)
 report["candidate_exact_restored"]=true
 report["candidate_qa_only"]=true
 print("A151_WET_APPEARANCE_CANDIDATE_CAPTURED")
