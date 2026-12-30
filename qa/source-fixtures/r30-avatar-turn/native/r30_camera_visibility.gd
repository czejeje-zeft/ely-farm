extends RefCounted
## Actual ray/frustum and same-camera native owner-mask gate; no world edits.
static func projection(camera:Camera3D,bounds:AABB,size:Vector2)->Dictionary:
 var low:=Vector2(INF,INF);var high:=Vector2(-INF,-INF)
 for i in range(8):
  var p:Vector3=bounds.get_endpoint(i)
  if camera.is_position_behind(p):return {"ok":false,"reason":"mesh bound behind camera"}
  var xy:Vector2=camera.unproject_position(p);low=low.min(xy);high=high.max(xy)
 var extent:Vector2=high-low
 return {"ok":low.x>=24. and low.y>=24. and high.x<=size.x-24. and high.y<=size.y-24. and extent.y>=300. and extent.x>=80.,"lo":[low.x,low.y],"hi":[high.x,high.y],"extent":[extent.x,extent.y]}
static func clear_rays(world:World3D,origin:Vector3,targets:Array,exclude:Array[RID])->Dictionary:
 var blocked:Array=[];var rays:int=0
 for t in targets:
  var target:Vector3=t
  for endpoints in [[origin,target],[target,origin]]:
   var q:=PhysicsRayQueryParameters3D.create(endpoints[0],endpoints[1],1,exclude);q.hit_from_inside=true
   var hit:Dictionary=world.direct_space_state.intersect_ray(q);rays+=1
   if not hit.is_empty():
    var owner:String=str(hit.collider.get_path()) if hit.collider is Node else str(hit.collider)
    blocked.append({"owner":owner,"position":str(hit.position),"from":str(endpoints[0]),"to":str(endpoints[1])})
 return {"ok":blocked.is_empty(),"ray_count":rays,"blocked":blocked}
static func contrast(a:Color,b:Color)->float:
 return maxf(maxf(absf(a.r-b.r),absf(a.g-b.g)),absf(a.b-b.b))
static func owner_mask(shown:Image,hidden:Image,restored:Image,projected:Dictionary)->Dictionary:
 if shown==null or hidden==null or restored==null or shown.is_empty() or hidden.is_empty() or restored.is_empty():return {"ok":false,"reason":"missing native raster"}
 if shown.get_size()!=hidden.get_size() or shown.get_size()!=restored.get_size():return {"ok":false,"reason":"native raster extent mismatch"}
 var x0:int=maxi(0,floori(float(projected.lo[0])));var y0:int=maxi(0,floori(float(projected.lo[1])))
 var x1:int=mini(shown.get_width(),ceili(float(projected.hi[0])));var y1:int=mini(shown.get_height(),ceili(float(projected.hi[1])))
 var counts:Array=[0,0,0];var tested:int=0;var unstable:int=0
 for y in range(y0,y1,2):
  var band:int=clampi(int(3.*float(y-y0)/maxf(1.,float(y1-y0))),0,2)
  for x in range(x0,x1,2):
   var a:Color=shown.get_pixel(x,y);var b:Color=hidden.get_pixel(x,y);var c:Color=restored.get_pixel(x,y);tested+=1
   if contrast(a,c)>.02:unstable+=1;continue
   if contrast(a,b)>.04 and contrast(c,b)>.04:counts[band]+=1
 var total:int=int(counts[0])+int(counts[1])+int(counts[2])
 return {"ok":total>=1200 and mini(mini(counts[0],counts[1]),counts[2])>=200 and float(total)/maxf(1.,float(tested))>=.05,"changed_stable_sample_count":total,"changed_upper_mid_lower_samples":counts,"sample_grid_stride_px":2,"tested_samples":tested,"unstable_samples":unstable,"approx_changed_pixels_lower_bound":total,"same_camera_native_visible_hidden_restored":true,"projection":projected}
