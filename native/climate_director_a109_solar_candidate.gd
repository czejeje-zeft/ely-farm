extends ClimateDirectorA39
## New successor only. Legacy base virtual hook contains no new preloads.
const Sun109=preload("res://solar_binding_a109_candidate.gd")
var solar_binding109:Sun109
func apply_solar_sky_sample(s:Dictionary)->void:
 if not s.has("solar"):
  if solar_binding109:solar_binding109.apply(s,false);solar_binding109=null
  super.apply_solar_sky_sample(s);return
 if not solar_binding109:
  solar_binding109=Sun109.new();solar_binding109.setup(sun,sky_shader)
 solar_binding109.apply(s,true)
