extends "res://house_a112_interior_r61_candidate.gd"
## Exact immutable procedural mesh prototype reuse. Same inherited source
## visual_box path on misses; same original material and transform on hits.
## No geometry simplification, no hidden object, no collider/anchor changes.
var enabled:bool=true
var prototypes:Dictionary={}
var calls:int=0
var hits:int=0
var misses:int=0
var bevel_hits:int=0
var bevel_misses:int=0
var visual_box_cpu_usec:int=0
func visual_box(owner:Node3D,size:Vector3,pos:Vector3,mat:Material,r:float=0)->MeshInstance3D:
 var start:int=Time.get_ticks_usec();calls+=1
 var radius:float=minf(r,minf(size.x,minf(size.y,size.z))*.34) if r>0. else 0.
 # Variant array keys are not used because reference identity differs. Binary
 # exact float components retain full precision; no rounded dimensional key.
 var key:String=var_to_bytes([size,radius,mat.get_instance_id() if mat else 0]).hex_encode()
 var n:MeshInstance3D
 if enabled and prototypes.has(key):
  n=MeshInstance3D.new();n.mesh=prototypes[key];n.position=pos;owner.add_child(n);hits+=1
  if r>0.:bevel_hits+=1
 else:
  n=super.visual_box(owner,size,pos,mat,r);misses+=1
  if r>0.:bevel_misses+=1
  if enabled:prototypes[key]=n.mesh
 visual_box_cpu_usec+=Time.get_ticks_usec()-start
 return n
func metrics()->Dictionary:
 return {"enabled":enabled,"visual_box_calls":calls,"hits":hits,"misses":misses,"bevel_hits":bevel_hits,"bevel_misses":bevel_misses,"unique_cached_meshes":prototypes.size(),"visual_box_cpu_ms":float(visual_box_cpu_usec)/1000.}
