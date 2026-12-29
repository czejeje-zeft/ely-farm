extends "res://kitchen_stations_a100r2_ui.gd"
const SourceFit=preload("res://kitchen_source_fit_a112_r61.gd")
func install(h:HouseA15Builder,p:EstatePlayer,processor:SimKitchenJobsS4,local_job_scheduler:bool=true)->Dictionary:
 var proof:Dictionary=super.install(h,p,processor,local_job_scheduler)
 proof["r6_source_cookware"]=SourceFit.new().apply(h,visuals)
 return proof
