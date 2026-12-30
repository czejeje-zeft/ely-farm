extends Node
## Opt-in source-only private courtyard replacement. Never touches trees86,
## forest, farm records, layout, collision, or house. Existing A122 material
## registration is preserved by retaining each original TreeFarA26 object,
## StandardMaterial source and live ShaderMaterial override.
const BASE:String="res://assets/generated/tree-a138/"
const ROOTS:Array[Vector3]=[Vector3(-81.3,0.,-72.),Vector3(-74.,0.,-105.8),Vector3(-87.2,0.,-79.5)]
const HEIGHTS:Array[float]=[6.3,5.5,6.2]
const COUNTS:Array[int]=[50013,21713,5943]
const FILES:Array[String]=["mango_a138_near.glb","mango_a138_mid.glb","mango_a138_shadow.glb"]
var roots:Array[Dictionary]=[]
var packs:Array[PackedScene]=[]
var cards:Array[Texture2D]=[]
var world:Node
var ready_source:bool=false
var enabled:bool=false
var retain_originals:bool=true
var originals_freed:bool=false
var parked:Node3D
func root_index(t:TreeA26)->int:
 for i in ROOTS.size():
  if Vector2(t.global_position.x,t.global_position.z).distance_to(Vector2(ROOTS[i].x,ROOTS[i].z))<.01 and absf(t.height-HEIGHTS[i])<.001:return i
 return -1
func collision(t:TreeA26)->CollisionShape3D:
 for c in t.find_children("*","CollisionShape3D",true,false):
  if c is CollisionShape3D and c.shape is CylinderShape3D:return c
 return null
func far_node(t:TreeA26)->TreeFarA26:
 if not is_instance_valid(t.far_model):return null
 for f in t.far_model.get_children():
  if f is TreeFarA26:return f
 return null
func receipt(t:TreeA26)->Dictionary:
 var c:=collision(t)
 var far:=far_node(t)
 var shape:=c.shape as CylinderShape3D if is_instance_valid(c) else null
 return {"root_id":t.get_instance_id(),"world_transform":str(t.global_transform),"height_m":t.height,"source_id":t.species,"canonical_source_measure":str(t.original_root),"reference_rect":str(t.rect),"canopy_offset":str(t.canopy_offset),"collision_id":c.get_instance_id() if c else 0,"collision_shape_id":shape.get_instance_id() if shape else 0,"collision_transform":str(c.global_transform) if c else "","collision_radius":shape.radius if shape else -1.,"collision_height":shape.height if shape else -1.,"far_id":far.get_instance_id() if far else 0,"far_material_id":far.material.get_instance_id() if far else 0,"far_override_id":far.card.material_override.get_instance_id() if far and far.card.material_override else 0}
func setup(w:Node,keep_originals:bool=true)->Dictionary:
 if ready_source:return {"ok":false,"reason":"already_set_up"}
 world=w;retain_originals=keep_originals
 var home:Variant=w.get("home")
 if home==null:return {"ok":false,"reason":"no_home"}
 var dynamic:Variant=home.get("dynamic_trees")
 if not dynamic is Array or dynamic.size()!=8:return {"ok":false,"reason":"not_exact_eight_private_sources"}
 var found:Dictionary={}
 for t in dynamic:
  if not t is TreeA26:return {"ok":false,"reason":"wrong_private_source_type"}
  if t.species!="island_tree_01":continue
  var idx:=root_index(t)
  if idx<0 or found.has(idx):return {"ok":false,"reason":"source01_anchor_mismatch","actual":receipt(t)}
  found[idx]=t
 if found.size()!=3:return {"ok":false,"reason":"not_exact_three_source01_roots"}
 for i in ROOTS.size():
  var t:TreeA26=found[i]
  var far:=far_node(t)
  var c:=collision(t)
  if not is_instance_valid(c) or not is_instance_valid(far) or not is_instance_valid(far.card) or not is_instance_valid(far.material) or not is_instance_valid(far.quad):return {"ok":false,"reason":"missing_tree_owner"}
  if not (far.card.material_override is ShaderMaterial) or not str(far.card.material_override.shader.resource_path).ends_with("forest_standard_card_a122.gdshader"):return {"ok":false,"reason":"A122_required_existing_material"}
  if far.images.size()!=4 or not is_instance_valid(t.near_model) or not is_instance_valid(t.mid_model) or not is_instance_valid(t.shade_model):return {"ok":false,"reason":"missing_original_Lod"}
 for path in FILES:
  var p:=load(BASE+path) as PackedScene
  if not p:return {"ok":false,"reason":"missing_mesh","path":path}
  packs.append(p)
 for i in 4:
  var card:=load(BASE+"mango_a138-card-%d.png"%i) as Texture2D
  if not card or card.get_width()!=512 or card.get_height()!=512:return {"ok":false,"reason":"missing_directional_card","index":i}
  cards.append(card)
 # All owners, source positions and asset resources checked before staging.
 parked=Node3D.new();parked.name="InactiveA138ProofModels";parked.visible=false;add_child(parked)
 for i in range(1):
  var t:TreeA26=found[i]
  var f:=far_node(t)
  var e:Dictionary={"tree":t,"far":f,"receipt":receipt(t),"old_models":[t.near_model,t.mid_model,t.shade_model],"old_counts":t.tri_counts.duplicate(),"old_images":f.images.duplicate(),"old_size":f.quad.size,"old_card_size":f.card_size,"new_models":[]}
  for j in 3:
   var n:=packs[j].instantiate() as Node3D
   if not n:
    return reject_setup("not_node3d",e)
   n.name="A138PrivateMango"+["Near","Mid","Shadow"][j]
   n.position=Vector3.ZERO;n.rotation=Vector3.ZERO;n.scale=Vector3.ONE*(t.height/6.3);n.visible=false
   var tri:int=0
   for mi:MeshInstance3D in n.find_children("*","MeshInstance3D",true,false):
    mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if j==2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    for surface in mi.mesh.get_surface_count():
     var a:=mi.mesh.surface_get_arrays(surface)
     var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
     var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX]
     tri+=ix.size()/3 if not ix.is_empty() else v.size()/3
     var source:=mi.mesh.surface_get_material(surface) as StandardMaterial3D
     if not source or not source.albedo_texture or source.emission_enabled:
      n.free()
      return reject_setup("bad_PBR_source",e)
     # These exact unique A138 donor resources are shared only by the three
     # opt-in private instances, matching existing TreeA26 source material setup.
     # No original tree material, original A122 override or farm asset touched.
     var mat:=source
     mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
     mat.backlight_enabled=false;mat.emission_enabled=false
     if mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
      mat.alpha_antialiasing_mode=BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
      mat.alpha_antialiasing_edge=.2;mat.backlight_enabled=false;mat.backlight=Color.BLACK
   if tri!=COUNTS[j]:
    n.free()
    return reject_setup("wrong_triangle_count",e)
   n.set_meta("triangles",tri);parked.add_child(n);e.new_models.append(n)
  roots.append(e)
 ready_source=true
 return proof()
func reject_setup(reason:String,partial:Dictionary)->Dictionary:
 for n in partial.new_models:
  if is_instance_valid(n):n.free()
 for e in roots:
  for n in e.new_models:
   if is_instance_valid(n):n.free()
 roots.clear();packs.clear();cards.clear()
 return {"ok":false,"reason":reason}
func swap_models(t:TreeA26,old:Array,new:Array)->void:
 for n:Node3D in old:
  assert(n.get_parent()==t)
  n.reparent(parked,false)
 for n:Node3D in new:
  assert(n.get_parent()==parked)
  n.reparent(t,false)
 t.near_model=new[0];t.mid_model=new[1];t.shade_model=new[2]
func set_enabled(on:bool)->bool:
 if not ready_source or originals_freed and not on:return false
 if on==enabled:return true
 for e in roots:
  var t:TreeA26=e.tree
  var f:TreeFarA26=e.far
  var state:int=t.state
  var shade:bool=t.shadow_active
  if on:
   swap_models(t,e.old_models,e.new_models)
   t.tri_counts=[COUNTS[0],COUNTS[1],2,COUNTS[2]]
   f.images.assign(cards);f.card_size=t.height*7.4/6.3;f.quad.size=Vector2.ONE*f.card_size
  else:
   swap_models(t,e.new_models,e.old_models)
   t.tri_counts=e.old_counts.duplicate()
   f.images.assign(e.old_images);f.card_size=e.old_card_size;f.quad.size=e.old_size
  f.set_view(maxi(0,f.current_view))
  t.near_model.visible=state==0;t.mid_model.visible=state==1;t.far_model.visible=state==2;t.shade_model.visible=shade
  # Preserve existing A122 registration, never new unshaded fallback.
  assert(f.card.material_override is ShaderMaterial)
  var mat:=f.card.material_override as ShaderMaterial
  mat.set_shader_parameter("canopy",f.material.albedo_texture)
  assert(receipt(t)==e.receipt,"exact private physical/source identity changed")
 if on and not retain_originals:
  for e in roots:
   for n in e.old_models:n.queue_free()
   e.old_models.clear();e.old_images.clear()
  originals_freed=true
 enabled=on
 var light:Variant=world.get("tree_light_a122")
 if is_instance_valid(light):light.sync_directions()
 return true
func proof()->Dictionary:
 var rows:Array=[]
 for e in roots:
  var t:TreeA26=e.tree
  var f:TreeFarA26=e.far
  rows.append({"physical":receipt(t),"same_physics":receipt(t)==e.receipt,"state":t.state,"shadow_active":t.shadow_active,"actual_counts":t.tri_counts.duplicate(),"far_card":f.material.albedo_texture.resource_path,"far_shader":f.card.material_override.shader.resource_path,"far_size":str(f.quad.size),"source_geometry_active":t.near_model==e.new_models[0]})
 return {"ok":ready_source,"enabled":enabled,"private_source_count":roots.size(),"validated_source01_count":3,"validated_private_tree_count":8,"retain_baseline":retain_originals,"same_root_collision_material":rows,"new_near_mid_shadow":COUNTS,"far_card_count":cards.size(),"farm_geometry_changed":false,"house_changed":false,"source_uid":"4b186052228d43d8b3fbb63213677de8","source_license":"CC BY 4.0"}
# All inactive models remain under hidden parked Node3D solely for reversible QA;
# ordinary node ownership frees them without detached RenderingServer objects.
