extends ClimateDirectorA39
## Sole opt-in A111 celestial owner. Shared nominal clock/weather remain A109.
const Lunar110=preload("res://lunar_binding_a110r21_candidate.gd")
var celestial_binding110:Lunar110
func apply_solar_sky_sample(s:Dictionary)->void:
 if not s.has("solar"):
  if celestial_binding110:celestial_binding110.apply(s,false);celestial_binding110=null
  super.apply_solar_sky_sample(s);return
 if not celestial_binding110:
  celestial_binding110=Lunar110.new();celestial_binding110.setup(sun,sky_shader)
 celestial_binding110.apply(s,true)
