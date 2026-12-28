from crop_growth import *
import unittest
def farm(crop,days, irrigation=True, nutrient=True, greenhouse=False, drought=False):
    p=Plot("P",crop,1000,greenhouse=greenhouse,nutrient_kg=[100.,100.,100.] if nutrient else [0.,0.,0.])
    for d in range(days):
        rain=0 if drought else weather(9,date(2027,1,1)+timedelta(days=d))
        record=p.day(d,rain,irrigation_l=6500 if irrigation else 0,temp_c=20 if crop=="lettuce" else 27)
        assert abs(record["water_before"]+record["rain"]+record["irrig"]-record["drainage"]-record["runoff"]-record["et"]-record["water_after"])<1e-8
        for b,l,u,a in zip(record["nutrients_before"],record["leaching"],record["uptake"],record["nutrients_after"]): assert abs(b-l-u-a)<1e-8
    return p
class CropTests(unittest.TestCase):
    def test_climate(self):
        for m in range(1,13):
            a=monthly_rain(7,2028,m)
            self.assertEqual(a,monthly_rain(7,2028,m));self.assertAlmostEqual(sum(a),RAIN[m-1]);self.assertEqual(sum(x>0 for x in a),WET[m-1])
        self.assertEqual(len(monthly_rain(1,2028,2)),29)
    def test_determinism(self):
        self.assertEqual(asdict(farm("maize_lamuru",100)),asdict(farm("maize_lamuru",100)))
    def test_stress(self):
        good=farm("maize_lamuru",95,drought=True);bad=farm("maize_lamuru",95,irrigation=False,drought=True);poor=farm("maize_lamuru",95,nutrient=False)
        self.assertGreater(good.dev,bad.dev);self.assertGreater(good.product_dm,bad.product_dm);self.assertGreater(good.product_dm,poor.product_dm)
    def test_greenhouse(self):
        p=Plot("a","lettuce",100,greenhouse=True);r=p.day(0,50,0,temp_c=20);self.assertEqual(r["rain"],0)
    def test_clock_and_save(self):
        p=farm("rice_inpari32",60);q=Plot(**json.loads(json.dumps(asdict(p))))
        self.assertEqual(advance_game_seconds(0,8640),86400);self.assertIsNone(q.day(59,10))
        self.assertEqual(q.day(60,10),p.day(60,10));self.assertEqual(asdict(p),asdict(q))
        with self.assertRaises(ValueError):q.day(62,10)
    def test_immature_and_single(self):
        p=farm("rice_inpari32",10)
        with self.assertRaises(ValueError):p.harvest()
        p=farm("rice_inpari32",140);lots=p.harvest("combine",True)
        self.assertAlmostEqual(sum(l.dry_kg for l in lots),p.produced_dm)
        self.assertTrue(p.ended)
        with self.assertRaises(ValueError):p.harvest()
        self.assertTrue(any(l.item.endswith("_seed") for l in lots))
        a=next(l for l in lots if l.trade);stock=Inventory(lots)
        prev=a.dry_kg; s=stock.sell(a.id,a.wet_kg/2);self.assertAlmostEqual(prev,a.dry_kg+s.dry_kg)
        with self.assertRaises(ValueError):stock.sell(a.id,a.wet_kg+1)
    def test_forage(self):
        p=farm("odot",95);l=p.harvest("mower");self.assertEqual(p.cycle,1)
        with self.assertRaises(ValueError):p.harvest("mower")
        for d in range(95,160):p.day(d,10,10000)
        l+=p.harvest("mower")
        self.assertEqual(p.cycle,2);self.assertAlmostEqual(sum(x.dry_kg for x in l),p.produced_dm)
    def test_picking(self):
        p=farm("chili_kencana",190);lots=[]
        for i in range(p.p["picks"]):lots+=p.harvest()
        self.assertTrue(p.ended);self.assertAlmostEqual(sum(x.dry_kg for x in lots),p.produced_dm)
        self.assertLessEqual(p.harvested_dm,p.target_product*(1+p.p["residue_dm_per_product_dm"])+1e-6)
    def test_all_profiles(self):
        for ident,p in PROFILES.items():
            self.assertTrue(p["source"].startswith("https://"))
            self.assertEqual(sorted(x[1] for x in p["phases"]),[x[1] for x in p["phases"]])
            self.assertEqual(p["phases"][-1][1],p["first_day"])
            plot=farm(ident,240)
            if plot.dev<plot.p["first_day"]:self.fail(f"{ident} never matured: {plot.dev}")
            if plot.p["mode"]=="picking":
                for _ in range(plot.p["picks"]):plot.harvest()
            else:plot.harvest()
            self.assertAlmostEqual(plot.produced_dm,plot.harvested_dm+plot.product_dm+plot.residue_dm)
    def test_transaction_bridge(self):
        p=farm("maize_lamuru",130);b=CropBridge()
        with self.assertRaises(ValueError):b.harvest_completed(p,"event-1","combine",1,1000)
        r=b.harvest_completed(p,"event-1","combine",3600,1000,True)
        self.assertEqual(r,b.harvest_completed(p,"event-1","combine",3600,1000,True))
        self.assertEqual(sum(x["dry_g"] for x in r["lots"]),round(p.harvested_dm*1000))
        self.assertTrue(all(isinstance(x["qty_base"],int) for x in r["lots"]))
        with self.assertRaises(ValueError):b.harvest_completed(p,"event-2","combine",3600,1000)
        hourly=[{"rain_mm":1.5,"temp_c":27,"solar_w_m2":300}]*24
        self.assertEqual(aggregate_cached_hours(hourly)["rain_mm"],36)
        with self.assertRaises(ValueError):aggregate_cached_hours(hourly[:-1])
if __name__=="__main__": unittest.main(verbosity=2)
