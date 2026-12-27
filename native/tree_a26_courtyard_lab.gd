extends "res://tree_a25_courtyard_lab.gd"
# Source dense coastal canopies and real root-based landscape placement.
var landscape_audit:Array=[]
const NEW_BEDS:Array=[Vector4(-5.3,5.8,2.6,3.0),Vector4(-6.3,18.2,2.7,2.7),Vector4(12.5,24.0,2.8,2.8),Vector4(21.5,10.5,2.6,3.0),Vector4(4.,-6.8,3.,2.7),Vector4(-10.5,19.5,2.8,2.9),Vector4(0.,24.0,2.,2.5),Vector4(18.1,-3.0,2.5,2.4)]
func bed_mask(p:Vector2)->float:
 var highest:float=super.bed_mask(p)
 for b:Vector4 in NEW_BEDS:highest=maxf(highest,1.-smoothstep(.82,1.06,((p-Vector2(b.x,b.y))/Vector2(b.z,b.w)).length()))
 return highest
func terrain()->void:
 var material:=ShaderMaterial.new();material.shader=load("res://courtyard_a26_ground.gdshader")
 for pair in [["lawn_color",A22+"Grass001-color.jpg"],["lawn_normal",A22+"Grass001-normalgl.jpg"],["grass_color",A22+"Grass004-color.jpg"],["grass_normal",A22+"Grass004-normalgl.jpg"],["soil_color","res://assets/generated/courtyard-ground/Ground037/diffuse.jpg"],["soil_normal","res://assets/generated/courtyard-ground/Ground037/nor_gl.jpg"]]:material.set_shader_parameter(pair[0],load(pair[1]))
 material.set_shader_parameter("beds",PackedVector4Array(BEDS+NEW_BEDS));house.body_box(garden,Vector3(90.,.10,90.),Vector3(0,-.05,0),material)
func landscape()->void:
 super.landscape()
 # Actual clustered fern and broad foliage around newly measured root positions.
 for i in range(NEW_BEDS.size()):
  var b:Vector4=NEW_BEDS[i]
  for j in range(3):
   var a:float=float(j)*2.399+float(i)*.72;var p:=Vector2(b.x+cos(a)*b.z*.57,b.y+sin(a)*b.w*.57)
   if occupied(p):continue
   var model_path:String=A22+"fern-a22-v%d-lod1.glb"%(j%2) if j<2 else PLANTS+"calathea_orbifolia_01_a-mid.glb"
   model(model_path,house.at(p.x,p.y,.004),.35+.13*j,a)
func rectangle_clearance(p:Vector2,r:Array)->float:
 var dx:float=maxf(maxf(float(r[0])-p.x,p.x-float(r[0]+r[2])),0.)
 var dz:float=maxf(maxf(float(r[1])-p.y,p.y-float(r[1]+r[3])),0.)
 return Vector2(dx,dz).length()
func verify()->void:
 for i in range(12):await get_tree().physics_frame
 player.set_orientation(PI,-.08)
 if rendered:
  for i in range(10):await RenderingServer.frame_post_draw
  assert(get_viewport().get_texture().get_image().save_png(out.path_join("actual-player-path-forward.png"))==OK)
 await walk_to(path_x(24.),24.,"A26 far path physically clear")
 if rendered:
  for i in range(10):await RenderingServer.frame_post_draw
  assert(get_viewport().get_texture().get_image().save_png(out.path_join("actual-player-path-end.png"))==OK)
 await walk_to(3.35,18.2,"return from cleared far path")
 await super.verify()

func _ready()->void:
 super._ready()
 out=ProjectSettings.globalize_path("res://../qa/quality/M1/tree-a26/courtyard-"+("detail" if high else "eco")+("-mobile" if mobile_profile else ""));DirAccess.make_dir_recursive_absolute(out)
 # Subtle real depth fog for humid garden atmospheric perspective; not volumetric scattering.
 for node in get_children():
  if node is WorldEnvironment:
   var e:Environment=node.environment;e.fog_enabled=true;e.fog_density=.00055;e.fog_light_color=Color("#c4cebf");e.fog_sky_affect=.025
 if rendered:
  var f:=FileAccess.open(out.path_join("placement-audit.json"),FileAccess.WRITE);f.store_string(JSON.stringify(landscape_audit,"\t"));f.close()
func make_tree(species:String,pos:Vector3,height:float,rotation:float)->void:
 var coord:=Vector2(pos.x+7.5,pos.z+9.);var old:=coord;var id:=species;var h:=height
 # Maintain sightline and actual route. Dense low/wide source canopy model,
 # not a botanical species claim, placed in groups with measured root clearance.
 if coord.x<0. and coord.y<10.:
  id="island_tree_02";coord=Vector2(-5.3,5.8);h=5.8
 elif coord.x<-4. and coord.x>-8. and coord.y<19. and coord.y>12.:
  id="island_tree_02";coord=Vector2(-6.3,18.2);h=5.8;rotation=.18
 elif coord.y>20. and coord.x>7.:
  id="island_tree_01";coord=Vector2(12.5,24.0);h=6.3
 elif coord.x>17. and coord.y>5.:
  id="island_tree_02";coord=Vector2(21.5,10.5);h=6.3
 elif coord.y<0. and coord.x<10.:
  id="island_tree_01";coord=Vector2(4.,-6.8);h=5.5
 elif coord.x<-8.:
  id="island_tree_01";coord=Vector2(-10.5,19.5);h=6.2
 elif coord.y>22. and coord.x<7.:
  id="island_tree_02";coord=Vector2(.0,24.0);h=5.5
 else:coord=Vector2(18.1,-3.0)
 var t:=TreeA26.new();var embed:float=-.11 if id.begins_with("island_") else .012;t.position=house.at(coord.x,coord.y,embed);t.rotation.y=rotation;garden.add_child(t);t.build(id,h,high)
 # Physical trunk base must stay out of measured house footprint, deck, and path.
 var clearance:float=absf(coord.x-path_x(coord.y))-.78 if coord.y>=11. and coord.y<=25.6 else 999.
 if clearance<t.trunk_collision_radius+.35:
  var sign0:float=-1. if coord.x<path_x(coord.y) else 1.;coord.x=path_x(coord.y)+sign0*(.78+t.trunk_collision_radius+.45);t.position=house.at(coord.x,coord.y,embed);clearance=absf(coord.x-path_x(coord.y))-.78
 dynamic_trees.append(t)
 var house_clear:float=INF
 for r in house.plan.footprint_rects:house_clear=minf(house_clear,rectangle_clearance(coord,r))
 var deck_clear:float=rectangle_clearance(coord,[0.,8.8,7.2,2.8])
 landscape_audit.append({"source":id,"previous_canopy_center_reference":[old.x,old.y],"trunk_anchor_plan_m":[coord.x,coord.y],"trunk_collision_radius_m":t.trunk_collision_radius,"root_radius_p90_m":t.root_radius,"path_edge_clearance_m":clearance,"collider_outside_path":clearance>t.trunk_collision_radius+.20,"house_edge_clearance_m":house_clear,"deck_edge_clearance_m":deck_clear,"collider_outside_building":house_clear>t.trunk_collision_radius+.25 and deck_clear>t.trunk_collision_radius+.25,"root_embed_m":embed,"height_m":h})
func card_tree(i:int,pos:Vector3,h:float,broadleaf:bool)->void:
 if broadleaf:
  make_tree("broadleaf",pos,h,float(i)*1.89);return
 var id:String="island_tree_01" if i%2==0 else "island_tree_02"
 var card:=TreeFarA26.new();card.position=pos-Vector3.UP*.08;card.rotation.y=float(i)*1.17;garden.add_child(card);card.build(id,h)
