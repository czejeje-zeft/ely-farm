extends RefCounted
class_name SurfaceMoistureA29
var saturation:float=0.
var ponding:float=0.
func advance(minutes:float,rain:float,cover:float=0.)->void:
 var t:float=maxf(0.,minutes);var r:float=clampf(rain,0.,1.)*(1.-clampf(cover,0.,1.))
 var target:float=clampf(r*1.5,0.,1.);var tau:float=4.5 if target>saturation else 65.
 saturation=lerpf(saturation,target,1.-exp(-t/tau))
 var pond_target:float=smoothstep(.57,.93,saturation)*r
 ponding=lerpf(ponding,pond_target,1.-exp(-t/(8. if pond_target>ponding else 38.)))
func state()->Dictionary:
 return {"version":1,"saturation":saturation,"ponding":ponding}
func restore(d:Dictionary)->bool:
 if d.get("version")!=1 or not d.has("saturation") or not d.has("ponding"):return false
 var a:float=float(d.saturation);var b:float=float(d.ponding)
 if not is_finite(a) or not is_finite(b) or a<0. or a>1. or b<0. or b>1.:return false
 saturation=a;ponding=b;return true
