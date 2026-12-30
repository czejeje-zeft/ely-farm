extends "res://a151_grass_r5_runtime_qa.gd"
# QA only. Every surface mutation after the exact inherited wet scene is temporary.
# Six extra captures: wetness-zero, restored wet, owner ID, unlit source, chart, final restored.
const COLORS={"lawn":Color(1.,0.,1.),"terrain":Color(1.,1.,0.),"paver":Color(1.,0.,0.),"near_leaf":Color(0.,1.,1.),"near_wood":Color(0.,0.,1.),"far_tree":Color(1.,.4,0.),"calathea":Color(.5,0.,1.)}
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
func render_shot(w:Node,out:String,tag:String)->void:
 await super.render_shot(w,out,tag)
 # A frame stall is covered by the external hard watchdog; reject long completed captures.
 assert(float(rows[-1].six_frames_ms)<=60000.,"Wet source per-shot 60s bound exceeded")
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
 var out:=marker_output(COLORS[category]) if marker else ("ALBEDO=ALBEDO+EMISSION; EMISSION=vec3(0.);" if category=="far_tree" else "EMISSION=vec3(0.);")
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
  var c:Color=COLORS[category];var q:=QuadMesh.new();q.size=Vector2(.035,.035)
  var n:=MeshInstance3D.new();n.mesh=q;n.position=Vector3(-.43+.12*i,.43,-.8);n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
func historical_moisture(w:Node,out:String)->void:
 var live:Dictionary=w.moisture.state()
 var replay_api:Script=load("res://wet_history_replay_a151r4.gd")
 var stop:float=float(report.actual_wet_weather.stamp)
 var replay:Dictionary=replay_api.replay(w.simulation_climate.history,stop,w.simulation_climate.seed_value,1.,12)
 var coarse:Dictionary=replay_api.replay(w.simulation_climate.history,stop,w.simulation_climate.seed_value,60.,12)
 assert(replay.ok and coarse.ok and w.moisture.state()==live)
 var fine:Variant=replay.witness
 assert(absf(fine.saturation-coarse.witness.saturation)<.005 and absf(fine.ponding-coarse.witness.ponding)<.01)
 var source_before:Dictionary=replay_api.surface_readback(w)
 assert(source_before.ok)
 var puddles:Array=[]
 for i in range(w.home.puddles.size()):
  puddles.append({"node":w.home.puddles[i],"visible":w.home.puddles[i].visible,"material":w.home.water_materials[i],"wetness":w.home.water_materials[i].get_shader_parameter("wetness")})
 var reflection:Variant=w.home.reflection;var reflection_active:bool=reflection.active if is_instance_valid(reflection) else false
 var reflection_source:Variant=reflection.source_camera if is_instance_valid(reflection) else null
 w.home.apply_wet(fine,get_viewport().get_camera_3d())
 await get_tree().process_frame
 await get_tree().process_frame
 var source_after:Dictionary=replay_api.surface_readback(w);assert(source_after.ok)
 report["wet_historical_moisture_replay"]={"live_before":live,"fine":replay.receipt,"coarse":coarse.receipt,"source_before":source_before,"after_existing_home_apply_wet":source_after,"actual_surface_after":wet_saved.map(func(e):return {"path":e.material.shader.resource_path,"param":e.key,"value":e.material.get_shader_parameter(e.key)}),"actual_stone_after":stone_saved.map(func(e):return {"color":str(e.material.albedo_color),"rough":e.material.roughness,"spec":e.material.metallic_specular}),"reflection_active":reflection.active if is_instance_valid(reflection) else false,"visible_puddles":puddles.filter(func(e):return e.node.visible).size(),"scope":"Original home.apply_wet standalone historical replay only; canonical weather and live moisture state untouched"}
 await render_shot(w,out,"wet-historical-home-replay")
 # Exact initial visual state, not guessed from live moisture.
 wetness_toggle(w,false)
 for e in puddles:e.node.visible=e.visible;e.material.set_shader_parameter("wetness",e.wetness)
 if is_instance_valid(reflection):reflection.active=reflection_active;reflection.source_camera=reflection_source
 await get_tree().process_frame
 await get_tree().process_frame
 assert(w.moisture.state()==live)
 for e in puddles:assert(e.node.visible==e.visible and e.material.get_shader_parameter("wetness")==e.wetness)
 var source_restored:Dictionary=replay_api.surface_readback(w);assert(source_restored==source_before)
 report["wet_historical_moisture_replay"]["source_restored"]=source_restored
 report["wet_historical_moisture_replay"]["initial_exact_restored"]=true
func actual_wet_weather(w:Node,out:String)->void:
 await super.actual_wet_weather(w,out)
 var original_rows_count:=rows.size();assert(original_rows_count==12)
 assert(report.actual_wet_weather.stamp==1809183600.0)
 assert(is_equal_approx(float(report.actual_wet_weather.canonical_wetness),.393469340287367))
 assert(get_viewport().get_camera_3d().global_position.distance_to(Vector3(-69.44052,1.616868,-77.75))<.0001)
 var before:=light_state(w);var geom:Dictionary=w.terrain_a151.geometry_receipt();var grass:Dictionary=w.grass_a150.fixed_receipt()
 report["wet_scene_lighting_baseline"]=before
 owner_collection(w);discover_wet(w)
 await historical_moisture(w,out)
 assert(light_state(w)==before)
 wetness_toggle(w,true)
 assert(light_state(w)==before)
 await render_shot(w,out,"wet-same-weather-dry-surfaces")
 wetness_toggle(w,false)
 assert(light_state(w)==before)
 await render_shot(w,out,"wet-restored-surfaces")
 await debug_pass(w,out,true)
 await debug_pass(w,out,false)
 await chart(w,out)
 assert(light_state(w)==before and w.terrain_a151.geometry_receipt()==geom and w.grass_a150.fixed_receipt()==grass)
 for e in targets:
  assert(material_witness(e.material)==e.witness.mat)
  if e.has("node_witness"):assert(node_witness(e.node)==e.node_witness)
 await render_shot(w,out,"wet-final-restored")
 assert(light_state(w)==before and w.terrain_a151.geometry_receipt()==geom and w.grass_a150.fixed_receipt()==grass)
 report["wet_scene_diagnostic"]={"qa_only":true,"actual_source_frame":true,"no_candidate_visual_claim":true,"weather_unchanged":true,"all_target_materials_exact_restored":true,"geometry_equal":true,"grass_exact":true,"sky_exact":before.sky==light_state(w).sky and before.photo_enabled==light_state(w).photo_enabled,"facade_exact":before.facade==light_state(w).facade,"calibrated_reflectance_linear":[.18,.5,.9],"marker_rgb":val(COLORS),"note":"Far A122 unlit witness retains baked source output (ALBEDO+EMISSION), not intrinsic reflectance."}
 report["wet_scene_diagnostic_views"]=rows.slice(original_rows_count)
 rows.resize(original_rows_count)
 print("A151_WET_SCENE_DIAGNOSTIC_CAPTURED")
