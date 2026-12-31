extends RefCounted
## Diagnostic-only exact existing moisture model replay over elapsed historical intervals.
## No direct live clock/ledger/state mutation, no material override or forced final saturation.
static func replay(history:RefCounted,stamp:float,seed:int,step_s:float=1.,hours:int=12)->Dictionary:
 if history==null or not is_finite(stamp) or step_s<=0. or step_s>60. or hours!=12:return {"ok":false,"reason":"bounded replay inputs"}
 var begin:float=stamp-float(hours)*3600.
 var dry:=SurfaceMoistureA29.new();var saturated:=SurfaceMoistureA29.new()
 if not saturated.restore({"version":1,"saturation":1.,"ponding":1.}):return {"ok":false,"reason":"initial sensitivity"}
 var t:=begin;var amount:=0.;var rows:=[];var count:=0
 while t<stamp:
  var stop:=minf(stamp,float(floori(t/3600.)+1)*3600.)
  var sample:Dictionary=history.sample(t,seed)
  if sample.is_empty() or stop<=t or not sample.has("rain") or not sample.has("rain_mm_per_hr") or not sample.has("source_index"):return {"ok":false,"reason":"actual historical interval unavailable"}
  var rain:float=float(sample.rain);var mm:float=float(sample.rain_mm_per_hr)
  if not is_finite(rain) or rain<0. or rain>1. or not is_finite(mm) or mm<0.:return {"ok":false,"reason":"actual historical rain invalid"}
  var interval_start:=t;var before:Dictionary=dry.state();var interval_amount:=mm*(stop-t)/3600.;amount+=interval_amount
  while t<stop:
   var delta:=minf(step_s,stop-t)
   if delta<=0.:return {"ok":false,"reason":"replay elapsed step"}
   # Exact original model takes elapsed GAME minutes + normalized artistic rain.
   # Same no-cover policy as A30. Interval rain is constant; never sample new endpoint hour.
   dry.advance(delta/60.,rain,0.);saturated.advance(delta/60.,rain,0.);t+=delta;count+=1
  rows.append({"start":interval_start,"end":stop,"source_index":sample.source_index,"source_local_unix":sample.source_local_unix,"rain_guard_used":sample.rain_guard_used,"rain_mm_per_hr":mm,"normalized_rain":rain,"rain_mm":interval_amount,"before":before,"after":dry.state()})
 var integrated:float=history.integrate_rain(begin,stamp,seed)
 var now:Dictionary=history.sample(stamp,seed)
 if now.is_empty() or absf(integrated-amount)>1e-8:return {"ok":false,"reason":"actual rain integral parity"}
 var d:Dictionary=dry.state();var s:Dictionary=saturated.state()
 if absf(d.saturation-s.saturation)>1e-5 or absf(d.ponding-s.ponding)>1e-5:return {"ok":false,"reason":"initial state sensitivity not converged","dry":d,"saturated":s}
 return {"ok":true,"witness":dry,"receipt":{"kind":"separate historical moisture diagnostic state, not current save","nominal_start":begin,"nominal_end":stamp,"seed":seed,"elapsed_game_seconds":stamp-begin,"step_seconds":step_s,"step_count":count,"rain_mm_exact_integral":integrated,"intervals":rows,"dry_initial_final":d,"saturated_initial_final":s,"convergence_saturation":absf(d.saturation-s.saturation),"convergence_ponding":absf(d.ponding-s.ponding),"current_interval_not_integrated":{"source_index":now.source_index,"rain_mm_per_hr":now.rain_mm_per_hr,"rain":now.rain,"instantaneous_visual_wetness":now.wetness}}}
static func surface_readback(w:Node)->Dictionary:
 if not is_instance_valid(w.terrain_a151) or not is_instance_valid(w.micro60) or not is_instance_valid(w.stone60):return {"ok":false,"reason":"actual owner unavailable"}
 var source_nodes:Array=[w.terrain_a151.a57,w.micro60.near_node,w.micro60.medium_node]
 var ground:Array=[]
 for i in range(source_nodes.size()):
  var n:=source_nodes[i] as MeshInstance3D
  if not is_instance_valid(n):return {"ok":false,"reason":"actual A57 owner missing"}
  var m:=n.material_override as ShaderMaterial
  if m==null or m.shader.code.sha256_text()!="320311a4a2270863a47a30eca970697493243045910d6da639c27d3c80f931f7":return {"ok":false,"reason":"actual A57 exact owner mismatch"}
  var wet:Variant=m.get_shader_parameter("surface_wetness")
  if not wet is float or not is_finite(wet):return {"ok":false,"reason":"A57 wet readback"}
  ground.append({"path":str(n.get_path()),"owner":n.get_instance_id(),"mesh_id":n.mesh.get_instance_id(),"material_id":m.get_instance_id(),"shader_sha256":m.shader.code.sha256_text(),"surface_wetness":wet,"visible":n.is_visible_in_tree(),"micro_patch":m.get_shader_parameter("micro_patch"),"clip_enabled":m.get_shader_parameter("clip_enabled"),"transform":str(n.global_transform)})
 if w.home.ground_wet!=source_nodes[0].material_override:return {"ok":false,"reason":"home ground wet owner not exact actual A57"}
 var stone:StandardMaterial3D=w.stone60.stone_mat
 if not stone or not w.home.wet_stone_materials.has(stone) or w.stone60.stone_count!=19 or w.stone60.collider_count!=19:return {"ok":false,"reason":"exact A60 source state"}
 var variants:Array=[];var total:=0
 for n in w.stone60.find_children("*","MultiMeshInstance3D",true,false):
  if not str(n.name).begins_with("RealFlagstoneVariant") or n.multimesh==null or n.multimesh.mesh.surface_get_material(0)!=stone or n.material_override!=null:return {"ok":false,"reason":"actual A60 owner material mismatch"}
  total+=n.multimesh.instance_count;variants.append({"path":str(n.get_path()),"owner":n.get_instance_id(),"mesh":n.multimesh.mesh.get_instance_id(),"material":stone.get_instance_id(),"count":n.multimesh.instance_count,"visible":n.is_visible_in_tree(),"transform":str(n.global_transform)})
 if total!=19 or variants.size()!=4:return {"ok":false,"reason":"actual A60 four variants 19 count"}
 var water:Array=[]
 for i in range(w.home.puddles.size()):
  var n:MeshInstance3D=w.home.puddles[i];var m:ShaderMaterial=w.home.water_materials[i]
  water.append({"path":str(n.get_path()),"owner":n.get_instance_id(),"material":m.get_instance_id(),"visible":n.visible,"wetness":m.get_shader_parameter("wetness")})
 var reflection:Dictionary={}
 if is_instance_valid(w.home.reflection):reflection={"owner":w.home.reflection.get_instance_id(),"active":w.home.reflection.active,"camera_id":w.home.reflection.source_camera.get_instance_id() if is_instance_valid(w.home.reflection.source_camera) else 0}
 var terrain_tile:ShaderMaterial=w.terrain_a151.tile.get_active_material(0)
 return {"ok":true,"local_live_moisture":w.moisture.state(),"canonical_instantaneous_tile_wetness":terrain_tile.get_shader_parameter("wetness"),"candidate_terrain_wetness":w.terrain_a151.native.live_wetness,"a57":ground,"a60":{"variants":variants,"stones":total,"colliders":w.stone60.collider_count,"material_id":stone.get_instance_id(),"color":str(stone.albedo_color),"color_components":[stone.albedo_color.r,stone.albedo_color.g,stone.albedo_color.b,stone.albedo_color.a],"roughness":stone.roughness,"specular":stone.metallic_specular,"normal_scale":stone.normal_scale,"normal_enabled":stone.normal_enabled,"ao_enabled":stone.ao_enabled,"ao_light_affect":stone.ao_light_affect,"albedo_path":stone.albedo_texture.resource_path,"normal_path":stone.normal_texture.resource_path,"rough_path":stone.roughness_texture.resource_path,"ao_path":stone.ao_texture.resource_path},"puddles":water,"reflection":reflection}
