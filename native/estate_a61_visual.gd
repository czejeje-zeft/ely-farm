extends "res://estate_a60_visual.gd"
# User explicitly requested restoration of A55 facade, without A56 cladding or stone plinth.
func run_profile()->void:
 assert(DisplayServer.get_name()!="headless");out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/facade-a61/compatibility");DirAccess.make_dir_recursive_absolute(out_a30);apply_new_candidate();apply_palette_and_lighting();climate_director.process_mode=Node.PROCESS_MODE_DISABLED;var h:EstateHomesteadA30=(geometry as EstateGeometryA30).homestead
 # Deliberately never instantiate HouseFinishA56. Preserve original A55 surfaces and 45 lamps.
 apply_ground_a57(h);micro59=Micro59.new();h.garden.add_child(micro59);micro59.install(ground_a57,0);flag60=Stone60.new();h.garden.add_child(flag60);flag60.replace_path(h);garden58=Garden58.new();h.garden.add_child(garden58);garden58.tune_and_batch(h.garden)
 assert(lights_a55.fixture_count==45 and h.house.doors.size()==15 and h.house.window_count==16 and not is_instance_valid(finish_a56));var sites=[{"id":"courtyard","at":Vector2(124.,44.),"target":geometry.v(130.,29.,1.3)},{"id":"path-close","at":Vector2(126.,43.),"target":geometry.v(125.5,40.5,.02)},{"id":"living-room","at":Vector2(125.85,31.9),"target":geometry.v(123.7,33.5,1.05)}]
 for s in sites:await shot60(s,720.,"restored-a55-day");await shot60(s,1260.,"restored-a55-night")
 overlay_root.hide();await shot60(sites[0],720.,"clean-restored-day");await shot60(sites[0],1260.,"clean-restored-night");overlay_root.show()
 var f:=FileAccess.open(out_a30.path_join("visual.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native":true,"samples":records60,"facade":"A55 exact mineral plaster, original wooden accents and stone columns only; no A56 vertical cladding or additional plinth","fixture_count":lights_a55.fixture_count,"stone_count":flag60.stone_count,"micro":micro59.proof(),"physical_android":false},"\t"));f.close();print("A61_RESTORED_FACADE_PASS ",records60.size());get_tree().quit()
