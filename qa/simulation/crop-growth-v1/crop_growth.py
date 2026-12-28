"""Independent crop reference. No Godot I/O; game-day authoritative input."""
from dataclasses import dataclass, field, asdict
from datetime import date, timedelta
from calendar import monthrange
import json, math, random
from pathlib import Path
PROFILES={p["id"]:p for p in json.loads((Path(__file__).parent/"profiles.json").read_text(encoding="utf-8-sig"))["profiles"]}
RAIN=(302,215,254,278,256,209,181,159,189,310,348,344)
WET=(15,12,13,14,13,10,9,8,10,14,17,17)
def monthly_rain(seed,year,month):
    n=monthrange(year,month)[1]
    rng=random.Random(f"{seed}:{year}:{month}")
    ds=rng.sample(range(n),WET[month-1])
    w=[rng.expovariate(1)+.25 for _ in ds]
    r=[0.]*n
    for d,v in zip(ds,w): r[d]=RAIN[month-1]*v/sum(w)
    return r
def weather(seed,day):
    return monthly_rain(seed,day.year,day.month)[day.day-1]
def clamp(x): return max(0.,min(1.,x))
@dataclass
class Lot:
    id: str
    item: str
    dry_kg: float
    moisture: float
    trade: bool=True
    @property
    def wet_kg(self): return self.dry_kg/(1-self.moisture)
@dataclass
class Inventory:
    lots: list=field(default_factory=list)
    def sell(self,lot_id,wet_kg):
        l=next(x for x in self.lots if x.id==lot_id)
        if not l.trade or wet_kg<=0 or wet_kg>l.wet_kg+1e-8: raise ValueError("not available")
        dm=wet_kg*(1-l.moisture); l.dry_kg=max(0,l.dry_kg-dm)
        return Lot(l.id+":sale",l.item,dm,l.moisture)
@dataclass
class Plot:
    id:str
    crop:str
    area_m2:float
    seed_day:int=0
    greenhouse:bool=False
    soil_capacity_mm:float=100.
    soil_mm:float=65.
    pond_mm:float=0.
    nutrient_kg:list=field(default_factory=lambda:[20.,10.,20.])
    dev:float=0.
    last_day:int=-1
    product_dm:float=0.
    residue_dm:float=0.
    pick_index:int=0
    cycle:int=0
    ended:bool=False
    damage:float=0.
    viable_fraction:float=1.
    harvested_dm:float=0.
    produced_dm:float=0.
    @property
    def p(self): return PROFILES[self.crop]
    def __post_init__(self):
        if self.area_m2<=0 or not 0<=self.viable_fraction<=1 or self.soil_capacity_mm<=0: raise ValueError("plot")
        self.last_day=max(self.last_day,self.seed_day-1)
    @property
    def target_product(self):
        p=self.p
        return p["reference_kg_ha"]*self.area_m2/10000*(1-p["reference_moisture"])*self.viable_fraction
    @property
    def horizon(self):
        p=self.p
        return p["first_day"]+(p["picks"]-1)*p["interval"] if p["mode"]=="picking" else (p["interval"] if p["mode"]=="regrowth" and self.cycle else p["first_day"])
    @property
    def phase(self):
        if self.ended: return "finished"
        if self.p["mode"]=="regrowth" and self.cycle: return "regrowth" if self.dev<self.horizon else "harvestable"
        if self.dev>=self.p["first_day"]: return "harvestable"
        return next(name for name,end in self.p["phases"] if self.dev<end)
    def day(self,absolute_day,rain_mm,irrigation_l=0,temp_c=27,eto_mm=4.,nutrients=(0,0,0)):
        if absolute_day<=self.last_day:return None
        if absolute_day!=self.last_day+1 or min(rain_mm,irrigation_l,eto_mm,*nutrients)<0:raise ValueError("nonsequential or negative day")
        self.last_day=absolute_day
        p=self.p; rain=0. if self.greenhouse else rain_mm
        irrig=irrigation_l/self.area_m2; before=self.soil_mm+self.pond_mm
        total=before+rain+irrig
        pond_cap=50. if p["system"]=="paddy" and self.dev<p["first_day"]-10 else 0.
        runoff=max(0.,total-self.soil_capacity_mm-pond_cap)
        total-=runoff
        soil=min(total,self.soil_capacity_mm); pond=total-soil
        wet_fraction=soil/self.soil_capacity_mm
        drainage=min(total,(1.5 if p["system"]=="paddy" else max(0.,soil-self.soil_capacity_mm*.8)*.15))
        total-=drainage
        # Kc progresses through crop cycle; ET actual cannot exceed water.
        progress=clamp(self.dev/max(1,self.horizon))
        kc=p["kc"][0]+(p["kc"][1]-p["kc"][0])*min(1.,progress/.35) if progress<.65 else p["kc"][1]+(p["kc"][2]-p["kc"][1])*(progress-.65)/.35
        demand=eto_mm*kc
        actual=min(total,demand*clamp(wet_fraction/p["soil_water_target_fraction"]))
        total-=actual; self.soil_mm=min(total,self.soil_capacity_mm); self.pond_mm=total-self.soil_mm
        for j,v in enumerate(nutrients): self.nutrient_kg[j]+=v
        before_n=self.nutrient_kg[:]
        leaching=[min(n,n*min(.03,drainage*.001)) for n in before_n]
        self.nutrient_kg=[n-l for n,l in zip(before_n,leaching)]
        water=clamp(wet_fraction/p["soil_water_target_fraction"])
        if p["system"]!="paddy" and runoff>0: water*=max(.55,1-runoff/160)
        lo,opt,hi=p["temperature_c"]
        heat=clamp((temp_c-lo)/(opt-lo) if temp_c<opt else (hi-temp_c)/(hi-opt))
        potential=self.target_product/self.horizon
        residue_ratio=p["residue_dm_per_product_dm"]
        required=[potential*(1+residue_ratio)*n/1000 for n in p["nutrient_kg_per_t_dm"]]
        ns=min([1.]+[n/q for n,q in zip(self.nutrient_kg,required) if q>0])
        stress=min(water,heat,ns)
        # Phenology slows under stress; growth reduction is additional. At maturity
        # wasted unharvested output is NOT generated by later elapsed calendar days.
        d=0. if self.ended else min(max(0.,self.horizon-self.dev),.25+.75*stress)
        self.dev+=d
        produced=potential*d*stress
        self.product_dm+=produced
        res=produced*residue_ratio; self.residue_dm+=res
        self.produced_dm+=produced+res
        uptake=[min(n,(produced+res)*q/1000) for n,q in zip(self.nutrient_kg,p["nutrient_kg_per_t_dm"])]
        self.nutrient_kg=[n-u for n,u in zip(self.nutrient_kg,uptake)]
        return {"water_before":before,"rain":rain,"irrig":irrig,"drainage":drainage,"runoff":runoff,"et":actual,"water_after":total,"stress":stress,"nutrients_before":before_n,"leaching":leaching,"uptake":uptake,"nutrients_after":self.nutrient_kg[:]}
    def harvest(self,method="manual",reserve_seed=False):
        p=self.p
        if self.ended or method not in p["harvest_method"]:raise ValueError("not harvestable/method")
        due=(self.horizon if p["mode"]=="regrowth" else p["first_day"])
        if p["mode"]=="picking": due+=self.pick_index*p["interval"]
        if self.dev+1e-8<due:raise ValueError("immature")
        final=p["mode"]!="picking" or self.pick_index+1==p["picks"]
        # Accumulated crop biomass is finite. Multiple picks remove at most
        # a seasonal share and last pick removes remainder.
        prod=self.product_dm if final else min(self.product_dm,self.target_product/p["picks"])
        res=self.residue_dm if final else 0.
        seed=prod*p["seed_dm_fraction"] if reserve_seed else 0.
        loss=prod*.03
        sold=prod-seed-loss
        prefix=f"{self.id}:{self.seed_day}:{self.cycle}:{self.pick_index}:{self.last_day}"
        batches=[Lot(prefix+":product",p["product"],sold,p["harvest_moisture"]),Lot(prefix+":loss","harvest_loss",loss,p["harvest_moisture"],False)]
        if seed: batches.append(Lot(prefix+":seed",p["product"]+"_seed",seed,p["reference_moisture"],False))
        if res: batches.append(Lot(prefix+":residue",p["residue"],res,p["residue_moisture"]))
        self.product_dm-=prod; self.residue_dm-=res; self.harvested_dm+=prod+res
        self.pick_index+=1
        if final:
            if p["mode"]=="regrowth":self.cycle+=1;self.dev=0.;self.pick_index=0
            else:self.ended=True
        return batches
def advance_game_seconds(current,real_seconds):
    if real_seconds<0:raise ValueError("clock backwards")
    return current+real_seconds*10


@dataclass
class CropBridge:
    """Reference transaction adapter. Caller owns matching actual equipment and clock.
    Plot is a harvest work cell, never an entire arbitrary field. Event ids persisted.
    """
    receipts:dict=field(default_factory=dict)
    def harvest_completed(self,plot,event_id,method,actual_work_seconds,capacity_m2_per_hour,reserve_seed=False):
        if event_id in self.receipts:
            r=self.receipts[event_id]
            if r["plot_id"]!=plot.id or r["method"]!=method:raise ValueError("event collision")
            return r
        if actual_work_seconds<0 or capacity_m2_per_hour<=0 or actual_work_seconds/3600*capacity_m2_per_hour+1e-8<plot.area_m2:raise ValueError("work not complete")
        maturity=plot.dev; lots=plot.harvest(method,reserve_seed)
        # Dry grams round in aggregate, distribute residual gram by largest remainder.
        raw=[x.dry_kg*1000 for x in lots]; dm=[math.floor(x) for x in raw]
        for i in sorted(range(len(raw)),key=lambda j:raw[j]-dm[j],reverse=True)[:round(sum(raw))-sum(dm)]:dm[i]+=1
        payload=[{"batch_id":x.id,"item_id":x.item,"qty_base":round(d/(1-x.moisture)),"unit":"g","dry_g":d,"moisture_fraction":x.moisture,"tradable":x.trade} for x,d in zip(lots,dm)]
        r={"event_id":event_id,"plot_id":plot.id,"crop_id":plot.crop,"method":method,"absolute_game_day":plot.last_day,"lots":payload,"maturity":maturity,"quality":"ungraded"}
        self.receipts[event_id]=r
        return r
def aggregate_cached_hours(hourly):
    """Adapter for exactly 24 authoritative local-hour ERA5 values; rainfall mm/h.
    ETo must be separately calibrated, not inferred from these fields alone.
    """
    if len(hourly)!=24:raise ValueError("day incomplete")
    return {"rain_mm":sum(x["rain_mm"] for x in hourly),"temp_c":sum(x["temp_c"] for x in hourly)/24,"solar_w_m2_mean":sum(x["solar_w_m2"] for x in hourly)/24}
