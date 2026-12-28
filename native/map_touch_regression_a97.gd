extends RefCounted
## Independent A97 map modal touch regression; requires actual estate and
## architecture's real controls. No direct callback calls or world teleport.
## Invoke after actual map initializes and before visual screenshot QA; synthetic
## ScreenTouch is never proof of physical Android, GPU or OS cutout behavior.
static func touch(world:Node,id:int,p:Vector2,pressed:bool,canceled:bool=false)->void:
 var e:=InputEventScreenTouch.new()
 e.index=id;e.position=p;e.pressed=pressed;e.canceled=canceled
 world.get_viewport().push_input(e,true)
static func drag(world:Node,id:int,p:Vector2,relative:Vector2)->void:
 var e:=InputEventScreenDrag.new()
 e.index=id;e.position=p;e.relative=relative
 world.get_viewport().push_input(e,true)
static func frames(world:Node,n:int=4)->void:
 for i in range(n):await world.get_tree().process_frame
static func tap(world:Node,b:Control,id:int=7)->void:
 assert(b.is_visible_in_tree(),"map QA: missing visible touch target")
 var p:Vector2=b.get_global_rect().get_center()
 touch(world,id,p,true);await frames(world,2);touch(world,id,p,false);await frames(world)
static func exact_actor_unchanged(world:Node,origin:Vector3,yaw:float,pitch:float)->void:
 assert(world.player.global_position.distance_to(origin)<0.015,"map touch unexpectedly moved player")
 assert(is_equal_approx(world.player.yaw,yaw) and is_equal_approx(world.player.pitch,pitch),"map touch unexpectedly moved camera")
 assert(world.player.touch_move_id==-1 and world.player.touch_look_id==-1,"gameplay captured modal touch")
static func run(world:Node,zoom_in:Button,zoom_out:Button,overview:Button,close_map:Button,zoom_value:Callable,overview_active:Callable)->Dictionary:
 assert(world.use_mobile_hud(),"map QA requires forced or actual mobile HUD")
 var hud:Node=world.immersive_r2
 if not world.map_ui.visible:await tap(world,hud.icons.map)
 assert(world.map_ui.visible and not world.player.control_enabled and not hud.root.visible)
 var e:Dictionary=world.mobile84.safe_edges
 var view:Rect2=world.get_viewport().get_visible_rect()
 var safe:=Rect2(view.position+Vector2(e.left,e.top),view.size-Vector2(e.left+e.right,e.top+e.bottom))
 var hit_sizes:Array=[]
 for b in [zoom_in,zoom_out,overview,close_map]:
  assert(b.is_visible_in_tree() and safe.grow(1.).encloses(b.get_global_rect()),"map control outside safe bounds")
  assert(b.size.x>=70. and b.size.y>=70.,"map touch target below 70 logical pixels")
  hit_sizes.append([b.size.x,b.size.y])
 var origin:Vector3=world.player.global_position
 var yaw:float=world.player.yaw;var pitch:float=world.player.pitch
 await tap(world,overview)
 assert(overview_active.call(),"Overview did not restore actual overview")
 var z0:float=float(zoom_value.call())
 await tap(world,zoom_in)
 var z1:float=float(zoom_value.call());assert(not is_equal_approx(z0,z1),"zoom-in touch did not change actual map extent")
 await tap(world,zoom_out)
 var z2:float=float(zoom_value.call());assert(absf(z2-z0)<absf(z1-z0),"zoom-out touch did not reverse extent")
 await tap(world,overview);assert(overview_active.call())
 # Cancel via explicit system cancellation and via dragging outside original target.
 var p:Vector2=zoom_in.get_global_rect().get_center();var outside:Vector2=safe.get_center()
 if zoom_in.get_global_rect().has_point(outside):outside=safe.position+Vector2(2.,2.)
 touch(world,4,p,true);await frames(world,2);touch(world,4,p,false,true);await frames(world)
 assert(is_equal_approx(float(zoom_value.call()),z0),"canceled modal tap executed zoom")
 touch(world,4,p,true);drag(world,4,outside,outside-p);await frames(world,2);touch(world,4,outside,false);await frames(world)
 assert(is_equal_approx(float(zoom_value.call()),z0),"drag-out modal tap executed zoom")
 # Two fingers away from controls must not leak into world movement/look.
 var q:Vector2=safe.get_center()+Vector2(90.,80.)
 touch(world,0,outside,true);touch(world,1,q,true);drag(world,0,outside+Vector2(-45.,25.),Vector2(-45.,25.));drag(world,1,q+Vector2(46.,-24.),Vector2(46.,-24.));await frames(world)
 touch(world,0,outside+Vector2(-45.,25.),false);touch(world,1,q+Vector2(46.,-24.),false);await frames(world)
 exact_actor_unchanged(world,origin,yaw,pitch)
 await tap(world,close_map)
 assert(not world.map_ui.visible and world.player.control_enabled and hud.root.visible,"Close did not restore actual controls")
 assert(world.player.touch_move_id==-1 and world.player.touch_look_id==-1 and world.router84.claims.is_empty(),"stale modal touch IDs after Close")
 await tap(world,hud.icons.map);assert(world.map_ui.visible and not world.player.control_enabled)
 await tap(world,close_map);assert(not world.map_ui.visible and world.player.control_enabled)
 return {"actual_modal_touch":true,"safe_hit_sizes":hit_sizes,"zoom_extent_before":z0,"zoom_extent_in":z1,"zoom_extent_out":z2,"overview_reset":true,"system_cancel_and_drag_out":true,"world_position_orientation_unchanged":true,"reopen_close":true,"physical_android":false}
