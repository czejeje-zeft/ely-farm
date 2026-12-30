import json,pathlib,sys
p=json.loads(pathlib.Path(sys.argv[1]).read_text());mode=sys.argv[2]
assert p["normal_menu_new_save_continue"] and p["canonical_goods_state_equal"]
assert p["live_clock_later"]["elapsed_game_ms"]>p["live_clock_started"]["elapsed_game_ms"]
for row in (p["new"],p["continue"]):
 assert row["r5_terrain"] is False
 if mode=="grass-only":
  assert p["actual_native"] and p["mode"]=="grass-only" and row["requested"] and row["applied"] and row["mode"]=="grass-only"
  assert row["setup"]["near_owners"]==4 and row["setup"]["source_site_count"]==1677
 else:
  assert not p["actual_native"] and p["mode"]=="original" and not row["applied"] and row["mode"]=="original"
  if mode=="held":assert row["requested"] and row["reason"]=="R5 terrain runtime held: separate approval required"
  else:assert not row["requested"]
if mode=="grass-only":
 assert p["actual_a57_roots"]["hits"]>=12 and p["actual_a57_roots"]["max_height_error_m"]<=.0005
 assert p["forced_postapply_exact_rollback"] and p["visual_geometry_and_weather_parity"] and p["native_clock_staged_visual_only"]
 assert len(p["views"])==10 and all(r["fixtures"]==45 and r["photo_enabled"] and r["size"]==[1280,700] and r["msaa"]==0 and r["scale"]==1 for r in p["views"])
print("A150_MODE_ROUTE_EXACT_PASS",mode)
