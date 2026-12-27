extends SceneTree
func _initialize()->void:
 call_deferred("test")
func test()->void:
 var tree:=TreeA25.new();root.add_child(tree);tree.build("jacaranda",8.,false)
 var distances:=[8.,10.8,13.,18.,22.,18.,16.,8.]
 var expected:=[0,0,1,1,2,2,1,0]
 for i in range(distances.size()):
  tree.update_state(distances[i]);var m:=tree.metrics();assert(m.lod==expected[i],"tree tier at "+str(distances[i])+" actual "+str(m.lod))
  assert(int(m.near_visible)+int(m.mid_visible)+int(m.far_visible)==1)
  assert(m.shadow_active==(distances[i]<18.))
 for o in tree.shade_model.find_children("*","MeshInstance3D",true,false):assert(o.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
 assert(tree.tri_counts[1]<tree.tri_counts[0] and tree.tri_counts[3]<tree.tri_counts[0])
 tree.queue_free()
 var scene:Node=load("res://tree_a25_courtyard_lab.tscn").instantiate();root.add_child(scene)
 var walls:Dictionary={}
 for w in scene.house.plan.walls:walls[str(w.id)]=w
 var count:int=0
 for node in scene.get_children():
  if not node is OccluderInstance3D:continue
  var section:Dictionary=node.get_meta("section");var wall:Dictionary=walls[section.wall]
  for opening in wall.openings:
   var width_overlap:float=minf(section.b,opening.end)-maxf(section.a,opening.start)
   var low:float=opening.sill if opening.kind=="window" else 0.
   var high:float=low+opening.height
   var height_overlap:float=minf(section.top,high)-maxf(section.y,low)
   assert(width_overlap<=.002 or height_overlap<=.002,"occluder overlaps transparent doorway/window")
  count+=1
 assert(count==scene.occluder_count and count>60)
 print("TREE_A25_STATE_OK tiers=",expected," occluders=",count," no_opening_overlap=true");scene.queue_free();quit()
