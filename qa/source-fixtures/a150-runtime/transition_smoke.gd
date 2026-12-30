extends Node
class HeadlessAdapter extends "res://grass_a150_runtime_adapter.gd":
 # Dummy renderer has no MultiMesh buffer readback. Test ownership and live
 # values only; actual native QA keeps unmodified exact production gate.
 func raw_sha(b:PackedByteArray)->String:return "HEADLESS_NO_READBACK" if b.is_empty() else super.raw_sha(b)
class HeadlessRejecting extends HeadlessAdapter:
 func transition_gate(_expected:Dictionary,_live:Array)->bool:return false
class Lawn extends Node3D:
 var sites:Array=[Vector3.ZERO]
 var batches:Dictionary={}
 var meshes:Dictionary={}
 var mesh_stats:Dictionary={}
func configure(a:Variant,l:Lawn)->void:
 a.lawn=l;a.initial_sites_sha=a.sites_sha()
 var im:=Image.create_empty(2,2,false,Image.FORMAT_RG8);a.coverage_tex=ImageTexture.create_from_image(im)
 var h:=Image.create_empty(2,2,false,Image.FORMAT_RF);a.grid_tex=ImageTexture.create_from_image(h);a.grid_dims=Vector2i(2,2);a.grid_step=Vector2.ONE
 var source:=Shader.new();source.code="shader_type spatial;uniform float wind_strength;uniform float wetness;uniform float lod;"
 for i in range(4):
  var m:=ShaderMaterial.new();m.shader=source;m.set_shader_parameter("wind_strength",.72);m.set_shader_parameter("wetness",.21);m.set_shader_parameter("lod",0.)
  var old:=BoxMesh.new();old.material=m
  var candidate:=PlaneMesh.new();candidate.material=m
  var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=old;mm.instance_count=1;mm.set_instance_transform(0,Transform3D.IDENTITY);mm.visible_instance_count=1
  var n:=MultiMeshInstance3D.new();n.multimesh=mm;l.add_child(n)
  var k:=str(i)+":0";l.batches[k]=mm;l.meshes[k]=old;l.mesh_stats[k]={"triangles":9240}
  a.rows.append({"key":k,"owner":mm,"original_mesh":old,"original_stats":{"triangles":9240},"material":m,"shader":source,"params":a.material_params(m),"candidate":candidate,"stats":{"triangles":9240}})
func _ready()->void:
 var lawn:=Lawn.new();add_child(lawn);var a:=HeadlessAdapter.new();configure(a,lawn)
 var before:=a.fixed_receipt();assert(a.set_enabled(true) and a.mode==2)
 for r in a.rows:r.material.set_shader_parameter("wind_strength",.43);r.material.set_shader_parameter("wetness",.68)
 var live:=a.live_params()
 assert(a.restore() and a.mode==0 and a.fixed_receipt()==before and a.live_params()==live)
 var lawn2:=Lawn.new();add_child(lawn2);var r:=HeadlessRejecting.new();configure(r,lawn2)
 var state:=r.fixed_receipt();var live2:=r.live_params()
 assert(not r.set_enabled(true) and r.mode==0 and r.fixed_receipt()==state and r.live_params()==live2)
 print("A150_SYNTHETIC_OWNER_LIVE_WEATHER_ROLLBACK_PASS_NO_BUFFER_READBACK");get_tree().quit(0)
