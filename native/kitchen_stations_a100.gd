extends KitchenStationsS4
const Visuals100=preload("res://kitchen_station_visuals_a100.gd")
const AnchorMap=preload("res://house_station_anchors_a100.gd")
func install(h:HouseA15Builder,p:EstatePlayer,processor:SimKitchenJobsS4,local_job_scheduler:bool=true)->Dictionary:
 house=h;actor=p;model=processor;owns_job_ticks=local_job_scheduler;assert(get_parent()==house and actor and model.ledger and model.clock)
 initial_collision_proof=collision_records();var f:=house.floor_y+.015
 visuals=Visuals100.new();visuals.name="PhysicalKitchenWorkObjectsS4";add_child(visuals);var visual_proof:Dictionary=visuals.build(h,processor)
 var actual:Dictionary=AnchorMap.new().build(house)
 var rows:Array=[]
 var schema:Dictionary={"kitchen-dry":["Kitchen dry cabinet","kitchen-dry",["kitchen-prep","house-carried"]],"kitchen-fridge":["Kitchen refrigerator","kitchen-fridge",["kitchen-prep","bakery-prep","house-carried"]],"kitchen-prep":["Kitchen prep board","kitchen-prep",["house-carried"]],"kitchen-stove":["Stove and pot","",[]],"kitchen-output":["Kitchen serving dishes","kitchen-output",["house-carried"]],"bakery-rack":["Bakery ingredient rack","bakery-rack",["bakery-prep","house-carried"]],"bakery-prep":["Bakery preparation storage","bakery-prep",["house-carried"]],"bakery-mixer":["Stand mixer","",[]],"bakery-bench":["Pastry bench and proof bowl","",[]],"bakery-oven":["Bakery oven","",[]],"bakery-output":["Bakery finished roll tray","bakery-output",["house-carried"]]}
 for id in schema:
  var q:Dictionary=actual[id];var def:=definition(id,schema[id][0],q.point,q.size,schema[id][1],schema[id][2]);def["source_id"]=q.source_id;def["room"]=q.room;def["actual_standing_approach"]=q.approach_plan;def["actual_source_bounds"]=q.actual_source_bounds;rows.append(def)
 for d in rows:
  var n:=Interaction.new();n.name=d.id;add_child(n);n.position=d.position;n.configure(d.id,d.title,d.size,Callable(self,"open_station"));stations[d.id]=n;definitions[d.id]=d
 var after:=collision_records();for id in initial_collision_proof:assert(after.get(id)==initial_collision_proof[id],"original collision altered")
 assert(after.size()==initial_collision_proof.size()+stations.size())
 build_modal();return {"station_count":stations.size(),"existing_collision_count":initial_collision_proof.size(),"added_thin_interaction_targets":stations.size(),"original_collision_shapes_and_transforms_unchanged":true,"visuals":visual_proof,"actual_source_layout":definitions.duplicate(true),"no_a55_change":true,"owns_job_ticks":owns_job_ticks,"shared_ledger_attached":true}
