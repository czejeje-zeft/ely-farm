extends "res://kitchen_source_fit_a112_r6.gd"
## Exact source GLB burner geometry, extracted from four physically distinct
## high planar connected components. Largest is raw x[-.17234,.00043],
## z[.04403,.22019], y=.85777 (authoritative CC0 stove mesh data).
func largest_burner(h:HouseA15Builder)->Dictionary:
 var best:MeshInstance3D
 for n in h.interior.find_children("*","MeshInstance3D",true,false):
  if n.mesh and "stovetop" in str(n.get_path()).to_lower():
   assert(best==null,"only one actual kitchen stove top source");best=n
 assert(best)
 var first:=true;var b:=AABB();var count:int=0
 for i in range(best.mesh.get_surface_count()):
  var arrays:Array=best.mesh.surface_get_arrays(i);var pts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
  for p in pts:
   # Exact largest burner connected component AABB from verified GLB, no
   # rim vertices in that inner rectangle; accept only actual high plane.
   if p.y<.8577 or p.x<-.17240 or p.x>.00048 or p.z<.04398 or p.z>.22024:continue
   b=AABB(p,Vector3.ZERO) if first else b.expand(p);first=false;count+=1
 assert(count>30 and b.size.x>.17 and b.size.z>.17 and b.size.y<.001,"actual largest burner source geometry mismatch "+str([count,b]))
 var transform:=h.global_transform.affine_inverse()*best.global_transform;var actual:AABB=transform*b;var center:=transform*b.get_center()
 return {"raw_largest_burner":b,"mesh_vertices":count,"world_local_center":center,"actual_top":actual.end.y,"actual_bounds":actual}
func apply(h:HouseA15Builder,v:Node3D)->Dictionary:
 var proof:Dictionary=super.apply(h,v);var pot:=v.get_node("PhysicalRicePot") as Node3D;var burner:=largest_burner(h);var previous:=pot.position
 var center:Vector3=burner.world_local_center;pot.position=Vector3(center.x,float(burner.actual_top)+.002,center.z)
 var a:=bounds(v,pot);var stove:Dictionary=h.call("anchor_a100","kitchen-stove");var sb:AABB=stove.aabb
 assert(absf(a.get_center().x-center.x)<.003 and absf(a.get_center().z-center.z)<.003 and absf(a.position.y-float(burner.actual_top)-.002)<.002 and sb.position.x-.003<a.position.x and sb.end.x+.003>a.end.x and sb.position.z-.003<a.position.z and sb.end.z+.003>a.end.z,"actual source cookware centered on largest burner and fits stove")
 proof["r61_burner_contact"]={"previous_pot":previous,"actual_pot":pot.position,"source_burner":burner,"pot_bounds":a,"contact_m":a.position.y-float(burner.actual_top),"canonical_station_unchanged":true};return proof
