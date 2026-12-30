import json,pathlib,sys
p=json.loads(pathlib.Path(sys.argv[1]).read_text());mode=sys.argv[2]
assert p["normal_menu_new_save_continue"] and p["canonical_goods_state_equal"]
assert p["live_clock_later"]["elapsed_game_ms"]>p["live_clock_started"]["elapsed_game_ms"]
for name in ["new","continue"]:
 g=p[name];t=p[name+"_terrain"]
 if mode=="grass+r5":
  assert p["actual_native"] and p["mode"]=="grass+r5" and g["requested"] and g["applied"] and g["mode"]=="grass+r5" and g["r5_terrain"]
  assert t["requested"] and t["applied"] and t["ok"] and t["source_geometry_and_collision_unchanged"] and t["exact_r5_dry_binding"]=="de1d98fbe136dccf7af4377286ac41bf36a6a7e5253ff6126692e0d24c3b593d"
  assert g["setup"]["near_owners"]==4 and g["setup"]["source_site_count"]==1677
  m=t["native_grid"]["metrics"];assert t["native_grid"]["regions"]==4 and t["native_grid"]["texture_count"]==3 and t["native_grid"]["collision_disabled"]
  assert m["true_positive"]==4237 and m["outer_full_cells"]==3694 and not m["protected_core_visible_vertices"] and not m["outer_cells_missing_corners"]
 else:
  assert not p["actual_native"] and p["mode"]=="original" and not g["applied"] and not g["r5_terrain"] and not t["applied"]
  if mode=="unsupported":assert t["requested"] and t["reason"]=="unsupported or unverified physical native platform" and g["requested"]
  else:assert not t["requested"] and not g["requested"]
if mode=="grass+r5":
 assert p["actual_a57_roots"]["hits"]>=12 and p["actual_a57_roots"]["max_height_error_m"]<=.0005
 assert p["forced_postapply_exact_rollback"] and p["visual_geometry_and_weather_parity"] and p["native_clock_staged_visual_only"]
 assert p["previsual_canonical_wetness"]==p["previsual_terrain_wetness"]
 w=p["actual_wet_weather"]
 assert w["sample"]["rain_mm_per_hr"]>=.5 and w["canonical_wetness"]>.05 and abs(w["canonical_wetness"]-w["terrain_wetness"])<1e-6
 assert len(p["views"])==12 and all(r["fixtures"]==45 and r["photo_enabled"] and r["size"]==[1280,700] and r["msaa"]==0 and r["scale"]==1 for r in p["views"])
 for r in p["views"]:
  if r["grass_mode"]==2:assert r["terrain_active"] and not r["source_tile_visible"] and abs(r["canonical_wetness"]-r["terrain_wetness"])<1e-6
  else:assert not r["terrain_active"] and r["source_tile_visible"]
print("A151_MODE_ROUTE_EXACT_PASS",mode)
