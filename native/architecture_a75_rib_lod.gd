extends Node
## A75 evidence-backed grain sidewall detail LOD, not architectural removal.
## Only the two exact 132x narrow steel-rib batches are affected.
## Existing physical geometry remains in memory; original wall and scanned
## PBR corrugation remain visible at every distance. No collider, material,
## residence facade, interior, or gameplay state is modified.
const RIB_SIZE:=Vector3(.045,4.78,.033)
const SHOW_PIXELS:=1.30
const HIDE_PIXELS:=1.00
var ribs:Array[MultiMeshInstance3D]=[]
var bounds:Array[AABB]=[]
var observed:Array[Dictionary]=[]
var elapsed:float=0.
var rendered:bool=false
func install(g:EstateGeometryA52)->void:
 for node in g.grain.architecture.find_children("*","MultiMeshInstance3D",true,false):
  var n:=node as MultiMeshInstance3D
  if not n.multimesh or not n.multimesh.mesh is BoxMesh:continue
  var mesh:=n.multimesh.mesh as BoxMesh
  if n.multimesh.instance_count==132 and mesh.size.distance_to(RIB_SIZE)<.0001:
   ribs.append(n)
 assert(ribs.size()==2,"A75 exact grain sidewall ribs")
 rendered=DisplayServer.get_name()!="headless"
 if rendered:
  for n in ribs:bounds.append(n.global_transform*n.multimesh.get_aabb())
  refresh()
func _process(dt:float)->void:
 if not rendered:return
 elapsed+=dt
 if elapsed<.24:return
 elapsed=0.;refresh()
func refresh()->void:
 if not rendered:return
 var cam:=get_viewport().get_camera_3d()
 if not cam:return
 var eye:=cam.global_position
 var view_size:=Vector2(get_viewport().size)
 # First/third-person cameras keep vertical FOV; handle KEEP_WIDTH as well.
 var render_span:float=(view_size.y if cam.keep_aspect==Camera3D.KEEP_HEIGHT else view_size.x)*get_viewport().scaling_3d_scale
 var focal_pixels:=render_span/(2.*tan(deg_to_rad(cam.fov)*.5))
 observed.clear()
 for i in range(ribs.size()):
  var n:=ribs[i]
  var b:=bounds[i]
  var nearest:=Vector3(clampf(eye.x,b.position.x,b.end.x),clampf(eye.y,b.position.y,b.end.y),clampf(eye.z,b.position.z,b.end.z))
  var distance:=maxf(.05,eye.distance_to(nearest))
  # Base wall already has physical corrugation in the normal map. These
  # supplemental 33mm solid ribs supply resolved, visible 3D edge detail
  # only when that width occupies at least one projected render pixel.
  var px:=focal_pixels*RIB_SIZE.z/distance
  if n.visible and px<HIDE_PIXELS:n.visible=false
  elif not n.visible and px>SHOW_PIXELS:n.visible=true
  observed.append({"node":str(n.get_path()),"instances":n.multimesh.instance_count,"distance_m":distance,"projected_rib_px":px,"visible":n.visible})
func metrics()->Dictionary:
 return {"rib_batches":ribs.size(),"physical_ribs_retained":264,"visual_batches":observed.duplicate(true),"threshold_show_px":SHOW_PIXELS,"threshold_hide_px":HIDE_PIXELS,"rendered":rendered,"geometry_collision_material_changed":false}
