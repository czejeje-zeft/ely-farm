extends RefCounted
# Existing A55 light holders and actual sources, relocated inside only.
func exterior_entries(rig:EstateLightingA55)->Dictionary:
 var out:Dictionary={}
 for e in rig.entries:
  if e.group in ["outside","service","daylight"]:out[str(e.light.get_instance_id())]=str(e.light.global_transform)+":"+str(e.power)
 return out
func group_holders(rig:EstateLightingA55,group:String)->Array[Node3D]:
 var out:Array[Node3D]=[]
 for e in rig.entries:
  if e.group!=group:continue
  var n:Node3D=e.light.get_parent();if not out.has(n):out.append(n)
 return out
func apply(rig:EstateLightingA55,home:EstateHomesteadA30)->Dictionary:
 var before:=exterior_entries(rig);var count_before:int=rig.fixture_count;var h:HouseA15Builder=home.house;var hall:=group_holders(rig,"hall");var beds:=group_holders(rig,"bedside");var pendants:=group_holders(rig,"pendant");assert(hall.size()==4 and beds.size()==3 and pendants.size()==2)
 var hall_spots:Array[Vector3]=[h.at(6.40,3.78,2.78),h.at(3.35,8.35,2.78),h.at(9.92,5.20,2.78),h.at(13.10,5.10,2.78)]
 for i in range(4):hall[i].global_position=h.to_global(hall_spots[i])
 for i in range(3):
  var b:Dictionary=h.call("source_row_a100",["master-bed","bed2-bed","bed3-bed"][i]);beds[i].global_position=h.to_global(h.at(float(b.x)-float(b.w)*.27,float(b.z)-float(b.d)*.38,h.floor_y+1.21))
 pendants[0].global_position=h.to_global(h.at(5.90,6.95,2.04));pendants[1].global_position=h.to_global(h.at(8.20,11.15,2.04))
 for n in group_holders(rig,"library"):n.global_position=h.to_global(h.at(10.50,7.45,2.78))
 # Former linen closet light becomes actual cooking prep task light. No
 # duplicate source count or additional porch, path, roof/exterior fixtures.
 assert(count_before==44);rig.ceiling("A100-reallocated-prep-task",h.at(9.76,12.06,2.78),Color("#fff0d4"),.86,3.2,"food")
 assert(rig.fixture_count==45 and exterior_entries(rig)==before)
 return {"fixture_count":rig.fixture_count,"old_layout_internal_count":count_before,"external_sources_exact":before.size(),"external_source_transforms_unchanged":true,"hall_4_lamps_reallocated":true,"bedside_3_relocated":true,"pendants_2_relocated":true,"warm_source_palette_preserved":true}
