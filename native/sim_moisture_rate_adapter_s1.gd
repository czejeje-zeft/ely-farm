extends SurfaceMoistureA29
## Only the legacy visual moisture interpolation is retained in the successor.
## S0 receipt drives elapsed minutes, never WorldClimate's 48x constant.
const Adapter=preload("res://sim_world_climate_adapter_s1.gd")
var sim_clock:Adapter
var last_to_ms:int=-1
func advance(_legacy_minutes:float,rain:float,cover:float=0.)->void:
 if not sim_clock or sim_clock.last_receipt.is_empty():return
 var r:Dictionary=sim_clock.last_receipt
 var to_ms:int=int(r.get("to_ms",0));if to_ms==last_to_ms:return
 last_to_ms=to_ms
 var minutes:float=float(r.get("elapsed_game_ms",0))/60000.0
 if minutes>0.:super.advance(minutes,rain,cover)
