extends RefCounted
class_name MobileQualityA76
## Candidate policy only. It never changes materials/LOD/scene visibility.
## Dynamic scaling is explicitly opt-in; only resolution can change.
## Measured frame time is not a measurement of GPU utilization.
const PRESETS = [
 {"label":"Eco", "target_fps":30, "scale":0.80, "min_scale":0.70, "msaa":0, "shadow_distance":16.0, "shadow_budget":1},
 {"label":"Balanced", "target_fps":30, "scale":0.90, "min_scale":0.80, "msaa":1, "shadow_distance":24.0, "shadow_budget":2},
 {"label":"Detail", "target_fps":60, "scale":1.0, "min_scale":1.0, "msaa":1, "shadow_distance":36.0, "shadow_budget":3}
]
var quality:int=0
var scale:float=0.8
var adaptive:bool=false
var slow_windows:int=0
var fast_windows:int=0
var cooldown:float=0.0
var samples:Array[float]=[]
var window_elapsed:float=0.0
var changes:int=0
var last_event:String="fixed"
func configure(preset:int,allow_adaptive:bool)->void:
 quality=clampi(preset,0,2);scale=PRESETS[quality].scale
 adaptive=allow_adaptive and quality<2
 slow_windows=0;fast_windows=0;cooldown=0.;window_elapsed=0.;samples.clear();changes=0
 last_event="adaptive" if adaptive else "fixed"
func preset()->Dictionary:return PRESETS[quality].duplicate()
func effective_label(output_pixels:Vector2i=Vector2i.ZERO)->String:
 var label:="%s | %d%% 3D%s"%[PRESETS[quality].label,roundi(scale*100.)," | adaptive" if adaptive else ""]
 if output_pixels.x>0 and output_pixels.y>0:
  var estimated:=nominal_render_pixels(output_pixels,scale)
  label+=" | ~%dx%d"%( [estimated.x,estimated.y] )
 return label
static func nominal_render_pixels(output_pixels:Vector2i,scale_factor:float)->Vector2i:
 # Estimate from actual rendered output; GL internal buffer alignment is not queried.
 return Vector2i(roundi(output_pixels.x*scale_factor),roundi(output_pixels.y*scale_factor))
func reset_samples()->void:
 samples.clear();window_elapsed=0.;slow_windows=0;fast_windows=0
func observe(frame_ms:float,dt:float,valid_gameplay:bool=true)->bool:
 # Exclude loading, pause/menu, app background, resumed frames and stalls.
 if not adaptive or not valid_gameplay or not is_finite(frame_ms) or frame_ms<=0. or frame_ms>200.:
  reset_samples()
  return false
 cooldown=maxf(cooldown-maxf(dt,0.),0.)
 samples.append(frame_ms);window_elapsed+=maxf(dt,0.)
 if window_elapsed<2.:return false
 var sorted:Array[float]=samples.duplicate();sorted.sort();samples.clear();window_elapsed=0.
 if sorted.size()<12:return false
 var med:float=sorted[sorted.size()/2]
 var p95:float=sorted[min(int(ceil(float(sorted.size())*.95))-1,sorted.size()-1)]
 var budget:float=1000./float(PRESETS[quality].target_fps)
 # Deliberately asymmetric hysteresis: down quickly, recover slowly.
 if med>budget*1.18 and p95>budget*1.35:
  slow_windows+=1;fast_windows=0
 elif med<budget*1.03 and p95<budget*1.16:
  fast_windows+=1;slow_windows=0
 else:slow_windows=0;fast_windows=0
 if cooldown>0.:return false
 var next:float=scale
 if slow_windows>=2:next=maxf(float(PRESETS[quality].min_scale),snappedf(scale-.05,.05))
 elif fast_windows>=4:next=minf(float(PRESETS[quality].scale),snappedf(scale+.05,.05))
 if is_equal_approx(next,scale):return false
 last_event="reduced-resolution" if next<scale else "restored-resolution"
 scale=next;changes+=1;cooldown=6.;reset_samples();return true
func apply_scale(viewport:Viewport)->void:
 viewport.scaling_3d_scale=scale
static func safe_margins(physical_window:Rect2,physical_safe:Rect2,logical_size:Vector2,padding:float=16.)->Dictionary:
 # Pure transform; supply screen-coordinate window & safe rect from the device.
 # Full scene remains edge-to-edge; only interactive overlay margins use result.
 if physical_window.size.x<=0. or physical_window.size.y<=0. or logical_size.x<=0. or logical_size.y<=0.:
  return {"left":padding,"right":padding,"top":padding,"bottom":padding}
 var intersection:=physical_window.intersection(physical_safe)
 if intersection.size.x<=0. or intersection.size.y<=0.:
  return {"left":padding,"right":padding,"top":padding,"bottom":padding}
 var ratio:=logical_size/physical_window.size
 return {"left":ceil((intersection.position.x-physical_window.position.x)*ratio.x+padding),"right":ceil((physical_window.end.x-intersection.end.x)*ratio.x+padding),"top":ceil((intersection.position.y-physical_window.position.y)*ratio.y+padding),"bottom":ceil((physical_window.end.y-intersection.end.y)*ratio.y+padding)}
