extends "res://estate_a69_forage_visual.gd"
func a33_path()->String:return "user://elyfarm-a70-fixed-review.json"
func review69()->void:
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/forage-a70/compatibility");DirAccess.make_dir_recursive_absolute(out_a30)
 # Freeze time and adaptive resolution via lookdev flag, not the animal/fish nodes.
 lookdev_mode=true;climate.running=false;get_viewport().scaling_3d_scale=.8;Engine.max_fps=60
 var sites=[{"id":"forage-edge","at":Vector2(123.,127.),"target":geometry.v(125.,130.,.25)},{"id":"forage-panorama","at":Vector2(120.,123.),"target":geometry.v(170.,144.,1.)},{"id":"courtyard","at":Vector2(124.,44.),"target":geometry.v(130.,29.,1.3)}]
 for s in sites:await capture69(s,"old-fixed")
 replace69()
 for s in sites:await capture69(s,"new-fixed")
 # Same exact geometry and transform, only leaf material and two matched rendered cards.
 var crops:CropFieldA47=(geometry as EstateGeometryA47).source_crops;refined=true;card_review="review3"
 for l in range(3):
  var mm:MultiMesh=crops.batches["meadow-grass-patch-"+str(l)][0];mm.mesh.surface_set_material(0,F.material(l,true))
 for side in ["front","side"]:
  var r:Array=crops.batches["meadow-grass-patch-3-"+side];var mm:MultiMesh=r[0];var q:QuadMesh=mm.mesh;var mat:ShaderMaterial=q.material;mat.shader=preload("res://forage_a70_card.gdshader");var p:=ProjectSettings.globalize_path("res://../qa/quality/M1/forage-a68/review3/card-"+side+"-cropped.png");var img:=Image.load_from_file(p);assert(img and not img.is_empty());mat.set_shader_parameter("color_map",ImageTexture.create_from_image(img));crops.card_mats.append(mat)
 for s in sites:
  await capture69(s,"refined-fixed")
  get_viewport().msaa_3d=Viewport.MSAA_2X;await capture69(s,"refined-msaa2")
  get_viewport().msaa_3d=Viewport.MSAA_DISABLED;await capture69(s,"refined-repeat")
 for r in records69:assert(is_equal_approx(float(r.resolution_scale),.8),"strict matched render resolution")
 assert(living.process_mode!=Node.PROCESS_MODE_DISABLED and fish_school.process_mode!=Node.PROCESS_MODE_DISABLED and lights_a55.fixture_count==45 and not use_a56_facade())
 var f:=FileAccess.open(out_a30.path_join("visual.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native":true,"fixed_scale":.8,"samples":records69,"forage":patch_proof,"actors_active":true,"physical_android":false,"facade":"A55 original unchanged"},"\t"));f.close();print("A70_FIXED_NATIVE_REVIEW_PASS ",records69.size());get_tree().quit()
