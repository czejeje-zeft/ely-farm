"""Fail closed on both actual same-product paths and cross-lane save integrity."""
import json,pathlib,sys
def read(p):return json.loads(p.read_text())
def result(p,marker):
 r=read(p/"proof.json");w=read(p/"watchdog.json")
 assert w["exit_code"]==0 and w["watchdog"] is None and w["proof_exists"] and w["actual_marker"]
 log=(p/"native.log").read_text();assert marker in log
 assert not any(x in log for x in ("SCRIPT ERROR","Parse Error","ERROR:","WARNING:","Leaked instance","ObjectDB"))
 return r
def saved(p):
 files=list((p/"xdg-data").rglob("elyfarm-a130-fish-s18-review-save.json"))
 assert len(files)==1,files
 s=read(files[0]);assert s["version"]==2 and s["inventory"]["version"]==2
 return s["farm_runtime_s4"]
def inactive_livestock(rt):
 assert rt["version"]==5 and not rt["livestock_arrived"] and not rt["arrival_event"]
 l=rt["livestock_s5"];assert len(l["animals"])==206 and l["completed_days"]==0 and l["processed_hours"]==0
 for a in l["animals"].values():assert a["egg_pending"]==0 and a["milk_pending_ml"]==0
 for key in ("consumed_dry_g","consumed_wet_g","consumed_water_ml"):assert not any(l[key].values())
 goods=rt["director"]["goods"]
 assert goods["lots"]["livestock-output"]==[]
 assert not any(x["item_id"] in {"duck-egg","goose-egg","turkey-egg","milk-raw"} for x in goods["lots"]["shop"])
 return goods
def conservation(row):
 assert row["closed_offered_mg"]==row["modeled_intake_mg"]+row["uneaten_mg"]
 assert row["modeled_intake_mg"]==row["growth_mg"]+row["metabolic_mg"]
 assert row["closed_offered_mg"]==row["growth_mg"]+row["pollution_generated_mg"]+row["nonpolluting_export_mg"]
 assert row["pollution_generated_mg"]==row["pollution_load_mg"]+row["pollution_removed_mg"]
 assert row["modeled_biomass_mg"]==row["modeled_initial_biomass_mg"]+row["growth_mg"]
def run(out):
 receipt=read(out/"combined-stage-receipt.json");assert receipt["stage_only"] and receipt["assets"]==815 and receipt["canonical_assets_and_data_preserved"] and receipt["s19_installed_source_exact"] and receipt["s24_stage_source_exact"]
 a=result(out/"s19-only","S19_ACTUAL_FULL_ESTATE_FISH_NEW_SAVE_CONTINUE_PASS")
 b=result(out/"combined-s19","S19_ACTUAL_FULL_ESTATE_FISH_NEW_SAVE_CONTINUE_PASS")
 c=result(out/"combined-s24","S24_ACTUAL_COMBINED_PRODUCT_PREARRIVAL_NEW_SAVE_CONTINUE_PASS")
 for p in (a,b):
  assert p["actual_full_estate"] and p["headless"] and p["actual_menu_new_save_continue"] and p["same_canonical_ledger_clock"] and p["save_schema5"] and p["model_reconstructed"]
  assert p["actual_source_station_rays"]==12 and p["source_fish"]==60 and p["source_facade45_preserved"] and len(p["actual_shop_receipts"])==2
  assert not any(p[k] for k in ("native_visual_claimed","physical_android_claimed","fish_harvest_enabled","biological_accuracy_claimed"))
 for phase in ("pending","closed","continued"):
  assert a[phase]["cells"]==b[phase]["cells"],"S19 model regression "+phase
  for row in b[phase]["cells"].values():conservation(row)
 for key in ("actual_full_estate","actual_combined_fish_product","fish_shared_ledger_clock_ready","headless","actual_menu_new_save_continue","prearrival_no_output","zero_ledger_transitions","actual_shop_empty_holding","save_schema5"):assert c[key],key
 assert c["native_nest_E_denials"]==8 and c["source_before"]==c["source_after"]
 assert c["source_before"]["roster"]==206 and c["source_before"]["year1_inactive"] and c["source_before"]["facade_a55_preserved"]
 assert set(c["source_before"]["anchors"])=={"hen","duck","goose","turkey"}
 assert all(x["source_box_count"]==3 and x["guard_closed"] for x in c["source_before"]["anchors"].values())
 assert not any(c[k] for k in ("year2_arrival_released","native_visual_claimed","physical_android_claimed"))
 # Real S19 save after midnight must still preserve the S24 Year1 inactive
 # animal roster and zero product output; S24 route itself starts a separate
 # fresh save and must not debit a fish offering or create a livestock product.
 g19=inactive_livestock(saved(out/"combined-s19"));g24=inactive_livestock(saved(out/"combined-s24"))
 fish19={k:v for k,v in g19["transactions"].items() if k.startswith("fish-offer-s18:")}
 assert len(fish19)==5 and sum(x["details"]["qty_base"] for x in fish19.values())==156
 assert not any(k.startswith("fish-offer-s18:") for k in g24["transactions"])
 proof={"actual_combined_product_headless":True,"actual_same_explicit_review_startup":True,"s19_only_first_verified":True,"s19_combined_growth_exact_prior":True,"actual_combined_s24_prearrival":True,"actual_s19_saved_livestock_inactive_after_midnight":True,"source_fish":60,"inactive_livestock_roster":206,"actual_fish_station_rays":12,"actual_livestock_nest_E_denials":8,"canonical_815_stage":True,"year2_arrival_released":False,"fish_harvest_enabled":False,"physical_android_claimed":False,"native_visual_claimed":False,"export_pending":True}
 (out/"combined-proof.json").write_text(json.dumps(proof,indent=2)+"\n")
 print("S19_S24_ACTUAL_COMBINED_REVIEW_HEADLESS_PASS")
if __name__=="__main__":run(pathlib.Path(sys.argv[1]))
