extends Node3D
# Exact existing canopy sites, source-backed whole-tree LODs. Decorative
# flowers, shrubs, greenhouse crops, courtyard planting and physics untouched.
const CARD_BASE="res://assets/generated/tree-a26/"
const CARD_SHADER=preload("res://forest_card_a73.gdshader")
const ROOT_RECORD=preload("res://tree_a26_root.gd")
const SOURCE_IDS=["island_tree_01","island_tree_02"]
var old:EstateFoliage
var camera_player:EstatePlayer
var tree_records:Array[Dictionary]=[]
var active:Dictionary={}
var mats:Array[ShaderMaterial]=[]
var source_mats:Dictionary={}
var groups_created:int=0
var near_triangles:int=0
var old_count:int=0
var source_count:int=0
var all_count:int=0
var tick:float=0.
var built:bool=false
var old_player:EstatePlayer
var old_active_visibility:Dictionary={}
var source_info:Dictionary={}
var card_meta:Dictionary={}
var enabled_new:bool=false
var retain_noncanonical_legacy:bool=false
var retained_legacy:int=0
var shadow_enabled:bool=false
var shadow_instance:Node3D
var shadow_candidate:int=-1
var shadow_triangles:int=0
func install(f:EstateFoliage)->void:
 old=f;old_player=f.player;camera_player=old_player
 if DisplayServer.get_name()=="headless":return
 card_meta=JSON.parse_string(FileAccess.get_file_as_string(CARD_BASE+"card-metrics.json"))
 for id in SOURCE_IDS:source_info[id]=ROOT_RECORD.cached_measure(id)
 var indexed:Dictionary={}
 for i in range(f.candidates.size()):
  var c:Dictionary=f.candidates[i];indexed[str(c.id)+":"+str(c.idx)]=i
 var bucket:Dictionary={}
 old_count=f.billboard_count
 for key in f.groups:
  var g:Dictionary=f.groups[key];var poses:Array=g.positions
  assert(poses.size()%2==0,"exact legacy crossed-tree pair")
  for k in range(0,poses.size(),2):
   var original:Transform3D=poses[k];var candidate:int=int(indexed.get(str(key)+":"+str(k),-1))
   var typ:int=int(g.typ)
   if retain_noncanonical_legacy and candidate<0:
    retained_legacy+=1;all_count+=1;continue
   var width:float=original.basis.x.length();var h:float=original.basis.y.length()
   var root:Vector3=original.origin-Vector3.UP*h*.5
   var center:Vector3=original.origin
   var id:String=""
   var yaw:float=atan2(original.basis.z.x,original.basis.z.z)
   if candidate>=0:
    var c:Dictionary=f.candidates[candidate]
    assert(root.distance_to(c.position)<.0001,"canonical tree anchor retained")
    id=SOURCE_IDS[candidate%2];var info:Dictionary=source_info[id];var bounds:AABB=info.bounds
    var ratio:float=float(card_meta[id+"-card-0.png"].ortho_size_m)/float(card_meta[id+"-card-0.png"].source_height_m)
    # Original planted canopy diameter is 2*crown, not padded photo-plane width.
    width=float(c.crown)*2.*float(card_meta[id+"-card-0.png"].ortho_size_m)/maxf(bounds.size.x,bounds.size.z)
    h=float(c.height)*ratio;center=root+Vector3.UP*float(c.height)*.5
    source_count+=1
   var new_basis:=Basis(Vector3.UP,yaw).scaled_local(Vector3(width,h,1.))
   var transform:=Transform3D(new_basis,center)
   var bk:String=str(key)+"|"+(id if candidate>=0 else "legacy"+str(typ))
   if not bucket.has(bk):bucket[bk]={"poses":[],"records":[],"id":id,"typ":typ}
   var bi:Dictionary=bucket[bk];var idx:int=bi.poses.size();bi.poses.append(transform);all_count+=1
   if candidate>=0:
    var c:Dictionary=f.candidates[candidate]
    bi.records.append({"candidate":candidate,"root":root,"height":float(c.height),"crown":float(c.crown),"rot":float(c.rot),"source":id,"index":idx,"tf":transform})
 assert(all_count==old_count and source_count==old.candidates.size(),"all exact tree sites retained")
 for key in bucket:
  var b:Dictionary=bucket[key];var group_poses:Array=b.poses;var m:=card_material(str(b.id),int(b.typ))
  var quad:=QuadMesh.new();quad.size=Vector2.ONE;quad.material=m
  var multi:=MultiMesh.new();multi.transform_format=MultiMesh.TRANSFORM_3D;multi.mesh=quad;multi.instance_count=group_poses.size()
  for i in range(group_poses.size()):multi.set_instance_transform(i,group_poses[i])
  # The shader turns the quads outside their original horizontal AABB. Supply
  # conservative spherical per-group extents so frustum culling cannot clip a crown.
  var first:bool=true;var bb:=AABB()
  for t:Transform3D in group_poses:
   var r:float=t.basis.x.length()*.5;var hy:float=t.basis.y.length()*.5
   var item:=AABB(t.origin-Vector3(r,hy,r),Vector3(r*2.,hy*2.,r*2.))
   bb=item if first else bb.merge(item);first=false
  multi.custom_aabb=bb.grow(.6)
  var node:=MultiMeshInstance3D.new();node.name="A73DirectionalCanopy";node.multimesh=multi;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;node.visibility_range_end=720.;node.visibility_range_end_margin=30.;add_child(node);groups_created+=1
  for rec in b.records:
   rec["batch"]=multi;tree_records.append(rec)
 built=true;set_enabled(true)
 print("A73_CANONICAL_TREES ",proof())
func card_material(id:String,typ:int)->ShaderMaterial:
 var key:=id if not id.is_empty() else "legacy"+str(typ)
 if source_mats.has(key):return source_mats[key]
 var m:=ShaderMaterial.new();m.shader=CARD_SHADER;m.set_shader_parameter("directional",not id.is_empty())
 for i in range(4):
  var tex:Texture2D=load(CARD_BASE+id+"-card-%d.png"%i) if not id.is_empty() else old.card_mats[typ].albedo_texture
  assert(tex!=null);m.set_shader_parameter("card%d"%i,tex)
 # Source cards carry the A26 native lighting already; avoid multiplying dark
 # shaded canopy by an additional near-black ambient tint.
 m.set_shader_parameter("tint",Color("#dce7cc") if id.is_empty() else Color("#fffbed"))
 source_mats[key]=m;mats.append(m);return m
func climate(s:Dictionary)->void:
 if not built:return
 var rain:=clampf(float(s.rain),0.,1.);var daylight:float=lerpf(.1,1.,float(s.daylight))*lerpf(1.,.72,rain)
 for m in mats:m.set_shader_parameter("climate_light",daylight);m.set_shader_parameter("humidity",rain)
func set_enabled(on:bool)->void:
 if not built:return
 enabled_new=on;visible=on
 if on:
  old.player=null;old.set_process(false)
  if retain_noncanonical_legacy:
   for card in old.cards:card.show()
   for c in old.candidates:old.set_card_visible(c,false)
  else:
   for card in old.cards:card.hide()
  if old.lazy_legacy_near_enabled:old.retire_near()
  else:
   for k in old.active:
    var item:Node3D=old.active[k];old_active_visibility[k]=item.visible;item.hide()
  refresh(true)
 else:
  for k in active.keys():remove_near(k)
  for card in old.cards:card.show()
  old.defer_near_to_successor=false;old.player=old_player;old.set_process(true)
  if retain_noncanonical_legacy:
   for c in old.candidates:old.set_card_visible(c,true)
  old.update_near(true)
  for k in old.active:
   if retain_noncanonical_legacy:old.set_card_visible(old.candidates[k],false)
   old.active[k].show()
func card_visible(r:Dictionary,on:bool)->void:
 var t:Transform3D=r.tf
 if not on:t=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.0001),t.origin+Vector3.DOWN*2.)
 r.batch.set_instance_transform(int(r.index),t)
func remove_near(k:int)->void:
 if not active.has(k):return
 if shadow_candidate==k:clear_shadow()
 var record:Dictionary=active[k];card_visible(record.record,true);record.node.hide();record.node.queue_free();active.erase(k)
func add_near(r:Dictionary,mode:String)->void:
 var id:String=r.source;var source:=load(CARD_BASE+id+"-"+mode+".glb") as PackedScene
 assert(source);var item:=source.instantiate() as Node3D;var ref:Dictionary=source_info[id];var b:AABB=ref.bounds;var anchor:Vector3=ref.anchor
 var root:=Node3D.new();root.name="A73MeasuredSourceCanopy";add_child(root);root.position=r.root;root.rotation.y=float(r.rot);root.add_child(item)
 var sc:=Vector3(float(r.crown)*2./b.size.x,float(r.height)/b.size.y,float(r.crown)*2./b.size.z)
 item.scale=sc;item.position=-anchor*sc
 var triangles:int=0
 for node in item.find_children("*","MeshInstance3D",true,false):
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  for i in range(node.mesh.get_surface_count()):
   var indices:PackedInt32Array=node.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX];triangles+=indices.size()/3
   var src:StandardMaterial3D=node.mesh.surface_get_material(i) as StandardMaterial3D
   if not src:continue
   var m:=src.duplicate() as StandardMaterial3D;m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
   if m.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
    m.alpha_antialiasing_mode=BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE;m.alpha_antialiasing_edge=.15;m.backlight_enabled=true;m.backlight=Color(.10,.16,.07)
   node.set_surface_override_material(i,m)
 card_visible(r,false);active[int(r.candidate)]={"node":root,"mode":mode,"record":r,"triangles":triangles}
func refresh(force:bool=false)->void:
 if not built or not enabled_new:return
 var cam:=get_viewport().get_camera_3d();if not cam:return
 var candidates:Array=[]
 for r in tree_records:
  var pos:Vector3=r.root;var d:=Vector2(pos.x-cam.global_position.x,pos.z-cam.global_position.z).length()
  if d<22.5+(1.5 if active.has(int(r.candidate)) else 0.):candidates.append([d,r])
 candidates.sort_custom(func(a,b):return a[0]<b[0])
 var choose:Dictionary={}
 # A same-cost single close tree; optionally a second cheaper real mid tree
 # when the first is not ECO detail. Existing default had one 138k-triangle tree.
 var spent:int=0
 for entry in candidates:
  var distance:float=entry[0];var r:Dictionary=entry[1];var k:int=r.candidate;var mode:="eco" if distance<8.0 else "mid"
  if active.has(k) and active[k].mode=="eco" and distance<9.5:mode="eco"
  elif active.has(k) and active[k].mode=="mid" and distance>7.:mode="mid"
  var tri:int=130846 if r.source==SOURCE_IDS[0] and mode=="eco" else 108520 if mode=="eco" else 71840 if r.source==SOURCE_IDS[0] else 53903
  if spent+tri>140000 or choose.size()>=2:continue
  choose[k]={"record":r,"mode":mode};spent+=tri
 for k in active.keys():
  if not choose.has(k) or str(active[k].mode)!=str(choose[k].mode):remove_near(k)
 for k in choose:
  if not active.has(k):add_near(choose[k].record,choose[k].mode)
 near_triangles=0;for k in active:near_triangles+=int(active[k].triangles)
 update_shadow(cam)
func clear_shadow()->void:
 if is_instance_valid(shadow_instance):shadow_instance.hide();shadow_instance.queue_free()
 shadow_instance=null;shadow_candidate=-1;shadow_triangles=0
func update_shadow(cam:Camera3D)->void:
 if not shadow_enabled:clear_shadow();return
 var closest:float=11.;var key:int=-1
 for k in active:
  var r:Dictionary=active[k].record;var root:Vector3=r.root
  var d:=Vector2(root.x-cam.global_position.x,root.z-cam.global_position.z).length()
  if d<closest:closest=d;key=k
 if key==shadow_candidate:return
 clear_shadow();if key<0:return
 var rec:Dictionary=active[key];var r:Dictionary=rec.record;var ref:Dictionary=source_info[r.source];var b:AABB=ref.bounds;var a:Vector3=ref.anchor
 var pack:=load(CARD_BASE+str(r.source)+"-shadow.glb") as PackedScene;assert(pack)
 shadow_instance=pack.instantiate() as Node3D;rec.node.add_child(shadow_instance)
 var sc:=Vector3(float(r.crown)*2./b.size.x,float(r.height)/b.size.y,float(r.crown)*2./b.size.z)
 shadow_instance.scale=sc;shadow_instance.position=-a*sc;shadow_candidate=key
 for node in shadow_instance.find_children("*","MeshInstance3D",true,false):
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
  for i in range(node.mesh.get_surface_count()):
   var indices:PackedInt32Array=node.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX];shadow_triangles+=indices.size()/3
func _process(dt:float)->void:
 if not enabled_new:return
 tick+=dt;if tick>=.30:tick=0.;refresh()
func proof()->Dictionary:
 return {"all_exact_tree_sites":all_count,"legacy_tree_sites":old_count,"canonical_source_tree_sites":source_count,"canonical_tree_records":tree_records.size(),"new_card_batches":groups_created,"old_card_triangles":old_count*4,"retained_legacy_background_sites":retained_legacy,"new_card_triangles":(all_count-retained_legacy)*2+retained_legacy*4,"near_actual_triangles":near_triangles,"near_actual_trees":active.size(),"actual_shadow_triangles":shadow_triangles,"decorative_plants_unchanged":true,"source":"Poly Haven CC0 island_tree_01 and island_tree_02 generic canopy; no claim of specific farm species"}
