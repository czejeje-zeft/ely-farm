extends "res://climate_director_a111_lunar_proposal.gd"
const Photo121=preload("res://lunar_binding_a121r2_photo_candidate.gd")
func apply_solar_sky_sample(s:Dictionary)->void:
 if not s.has("solar"):
  if celestial_binding110:celestial_binding110.apply(s,false);celestial_binding110=null
  super.apply_solar_sky_sample(s);return
 if not celestial_binding110:
  celestial_binding110=Photo121.new();celestial_binding110.setup(sun,sky_shader);celestial_binding110.photo_enabled=true
 celestial_binding110.apply(s,true)
