extends "res://estate_vegetation_a73.gd"
# Baked native source only. Both canonical island01 modes are completely
# prepared before input; original island02 source unchanged. No mesh array
# retrieval, cloning or structural edits in traversal-time LOD switches.
const BAKED={"island_tree_01":{"eco":130846,"mid":71840},"island_tree_02":{"eco":108520,"mid":53903}}
var ready_packs:Dictionary={}
var ready_materials:Dictionary={}
var prewarm_ms:float=0.
var switches:Array[Dictionary]=[]
func install(f:EstateFoliage)->void:
 retain_noncanonical_legacy=true
 if DisplayServer.get_name()!="headless":prepare_packs()
 super.install(f)
func prepare_packs()->void:
 var now:=Time.get_ticks_usec()
 for id:String in SOURCE_IDS:
  for mode:String in ["eco","mid"]:
   var key:=id+":"+mode;var suffix:="-a81-baked" if id=="island_tree_01" else ""
   var pack:=load(CARD_BASE+id+"-"+mode+suffix+".glb") as PackedScene
   assert(pack!=null,"staged baked asset must be imported")
   ready_packs[key]=pack
   var sample:=pack.instantiate() as Node3D;var all:Array=[]
   for node:MeshInstance3D in sample.find_children("*","MeshInstance3D",true,false):
    var mats_for_node:Array=[]
    for i in range(node.mesh.get_surface_count()):
     var src:=node.mesh.surface_get_material(i) as StandardMaterial3D
     if not src:mats_for_node.append(null);continue
     var m:=src.duplicate() as StandardMaterial3D;m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
     if m.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
      m.alpha_antialiasing_mode=BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE;m.alpha_antialiasing_edge=.15;m.backlight_enabled=true;m.backlight=Color(.10,.16,.07)
     mats_for_node.append(m)
    all.append(mats_for_node)
   ready_materials[key]=all;sample.free()
 prewarm_ms=(Time.get_ticks_usec()-now)/1000.
func add_near(r:Dictionary,mode:String)->void:
 var now:=Time.get_ticks_usec();var id:String=r.source;var key:=id+":"+mode
 var source:PackedScene=ready_packs[key];var item:=source.instantiate() as Node3D;var ref:Dictionary=source_info[id];var b:AABB=ref.bounds;var anchor:Vector3=ref.anchor
 var root:=Node3D.new();root.name="A83BakedSourceCanopy";add_child(root);root.position=r.root;root.rotation.y=float(r.rot);root.add_child(item)
 var sc:=Vector3(float(r.crown)*2./b.size.x,float(r.height)/b.size.y,float(r.crown)*2./b.size.z);item.scale=sc;item.position=-anchor*sc
 var surfaces:Array=ready_materials[key];var n:int=0
 for node:MeshInstance3D in item.find_children("*","MeshInstance3D",true,false):
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  for i in range(surfaces[n].size()):
   if surfaces[n][i]:node.set_surface_override_material(i,surfaces[n][i])
  n+=1
 assert(n==surfaces.size())
 card_visible(r,false);active[int(r.candidate)]={"node":root,"mode":mode,"record":r,"triangles":int(BAKED[id][mode])}
 record_switch({"event":"add","source":id,"mode":mode,"candidate":r.candidate,"elapsed_ms":(Time.get_ticks_usec()-now)/1000.})
func remove_near(k:int)->void:
 if not active.has(k):return
 var now:=Time.get_ticks_usec();var id:String=active[k].record.source;var mode:String=active[k].mode
 super.remove_near(k);record_switch({"event":"remove","source":id,"mode":mode,"candidate":k,"elapsed_ms":(Time.get_ticks_usec()-now)/1000.})
func record_switch(event:Dictionary)->void:
 switches.append(event)
 if switches.size()>512:switches.pop_front()
func proof()->Dictionary:
 var d:Dictionary=super.proof();d["baked_source_only"]=true;d["prewarmed_packed_scenes"]=ready_packs.size();d["prewarm_ms"]=prewarm_ms;d["runtime_mesh_edits"]=0;d["switches"]=switches.duplicate(true);return d
