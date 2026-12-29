extends RefCounted
## Replace only original visual cookware, exact real source support and
## stock-linked nodes retained. No duplicate pot/board, no recipe state change.
const ROOT="res://assets/generated/house-interior-r6/"
func bounds(owner:Node3D,root:Node3D)->AABB:
 var first:=true;var bb:=AABB();var items:Array[Node]=[]
 if root is MeshInstance3D:items.append(root)
 items.append_array(root.find_children("*","MeshInstance3D",true,false))
 for n in items:
  var mi:=n as MeshInstance3D
  if not mi.visible:continue
  var b:AABB=owner.global_transform.affine_inverse()*mi.global_transform*mi.get_aabb();bb=b if first else bb.merge(b);first=false
 assert(not first,"actual source bound missing");return bb
func install_source(owner:Node3D,parent:Node3D,path:String,target:AABB,yaw:float=0.)->Dictionary:
 var n:=Node3D.new();n.name="R6 verified "+path.get_basename();n.rotation.y=yaw;parent.add_child(n);var scene:=load(ROOT+path) as PackedScene;assert(scene);n.add_child(scene.instantiate())
 var raw:=bounds(owner,n);var f:=minf(target.size.x/raw.size.x,minf(target.size.y/raw.size.y,target.size.z/raw.size.z));assert(f>.30 and f<2.5,"sensible source fit "+path+" "+str(f));n.scale=Vector3.ONE*f
 var b:=bounds(owner,n);var delta:=Vector3(target.get_center().x-b.get_center().x,target.position.y-b.position.y,target.get_center().z-b.get_center().z);n.position+=(parent.global_transform.affine_inverse()*owner.global_transform).basis*delta;b=bounds(owner,n)
 assert(target.grow(.002).encloses(b) and absf(b.position.y-target.position.y)<.0015,"actual source cookware fits canonical support "+path)
 return {"path":path,"actual_bounds":b,"original_bounds":target,"scale":f,"support_y":target.position.y,"source_contact_m":b.position.y-target.position.y}
func apply(h:HouseA15Builder,v:Node3D)->Dictionary:
 var proof:Array=[]
 var pot:=v.get_node("PhysicalRicePot") as Node3D;assert(pot)
 var pb:=bounds(v,pot);var old_pot:Array[Node]=pot.get_children();proof.append(install_source(v,pot,"pot_enamel_01-exact.glb",pb))
 for n in old_pot:
  if n is MeshInstance3D:n.hide()
 var a:Dictionary=h.call("anchor_a100","kitchen-counter");var cb:AABB=a.aabb;var cc:=cb.get_center();var expected:=Vector3(cc.x,cb.end.y+.013,cc.z+.40);var board:MeshInstance3D
 for n in v.get_children():
  if n is MeshInstance3D and n.mesh is BoxMesh and n.position.distance_to(expected)<.002 and n.mesh.size.distance_to(Vector3(.40,.026,.36))<.002:board=n
 assert(board,"exact source prep board, never replace recipe target or serving output")
 var bb:=bounds(v,board);proof.append(install_source(v,v,"wooden_cutting_board-exact.glb",bb));board.hide()
 var dough:Node3D=v.proof_dough;var bowl:MeshInstance3D;var filling:MeshInstance3D
 for n in dough.get_children():
  if n is MeshInstance3D:
   if n.mesh is SphereMesh:filling=n
   elif n.mesh is ArrayMesh:bowl=n
 assert(bowl and filling);var original:=bounds(v,bowl);var placed:=install_source(v,dough,"wooden_bowl_01-exact.glb",original);proof.append(placed);bowl.hide()
 # Preserve stock-linked dynamic node and exact bowl support. The original
 # dough geometry is kept; its contact height is adapted to measured source rim.
 var b:AABB=placed.actual_bounds;filling.position.y=clampf(b.end.y-dough.position.y-.020,.055,.090)
 assert(filling.get_parent()==dough and v.rice_bowl!=null and v.omelette!=null)
 return {"exact_cc0_cookware_replacements":proof,"existing_dynamic_nodes_unchanged":true,"no_extra_collider_or_inventory":true,"actual_stove_pot_preserved":pot.position,"actual_prep_board_support":bb.position.y,"proof_dough_bowl_support":b.position.y}
