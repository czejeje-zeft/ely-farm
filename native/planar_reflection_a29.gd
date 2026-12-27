extends Node3D
class_name PlanarReflectionA29
# Actual mirrored camera and shared world; no static photo reflection.
const GROUND_LAYER:int=1<<18
const WATER_LAYER:int=1<<19
var view:SubViewport
var reflected_camera:Camera3D
var source_camera:Camera3D
var plane_height:float=.012
var interval:float=.13
var max_far:float=1000.
var active:bool=true
var elapsed:float=0.
var updates:int=0
func setup(cam:Camera3D,height:float,size:Vector2i=Vector2i(512,288))->void:
 source_camera=cam;plane_height=height;view=SubViewport.new();view.size=size;view.own_world_3d=false;view.world_3d=get_viewport().world_3d;view.render_target_update_mode=SubViewport.UPDATE_DISABLED;view.msaa_3d=Viewport.MSAA_DISABLED;view.transparent_bg=false;add_child(view)
 reflected_camera=Camera3D.new();reflected_camera.cull_mask=1048575 & ~(GROUND_LAYER | WATER_LAYER);view.add_child(reflected_camera);reflected_camera.make_current();sync()
func sync()->void:
 if not is_instance_valid(source_camera) or not is_instance_valid(view):return
 var xf:Transform3D=source_camera.global_transform;var mirror:=Basis(Vector3(1,0,0),Vector3(0,-1,0),Vector3(0,0,1));var b:=Basis(mirror*xf.basis.x,-(mirror*xf.basis.y),mirror*xf.basis.z).orthonormalized();var p:=xf.origin;p.y=plane_height*2.-p.y
 reflected_camera.global_transform=Transform3D(b,p);reflected_camera.fov=source_camera.fov;reflected_camera.near=source_camera.near;reflected_camera.far=minf(source_camera.far,max_far);reflected_camera.keep_aspect=source_camera.keep_aspect;view.render_target_update_mode=SubViewport.UPDATE_ONCE;updates+=1
func _process(delta:float)->void:
 if not active:return
 elapsed+=delta
 if elapsed>=interval:elapsed=0.;sync()
func texture()->Texture2D:
 return view.get_texture()
