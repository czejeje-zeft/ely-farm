extends RefCounted
class_name FishGrowthWaterS19
## Deterministic closed-calendar-day model only, with invented game parameters.
## No real nutritional/aquaculture claims. Feed is a ledger offering, not intake.
## Integer milligrams and arbitrary water stress index. No hydraulic exchange,
## mortality, spawning, harvest, sale, sensor/DO/pH or biological calibration.
const VERSION:int=1
const MAX_DAYS:int=36526
const MG_PER_G:int=1000
const SAMPLE_COUNT:int=12
# Initial nominal modeled biomass / cell (grams); appetite, growth-retention
# partition and pollution attenuation are independent, uncalibrated pilot values.
const PROFILE={
 "sepat":{"initial_g":216,"appetite_pm":42,"growth_pm":33*10,"attenuation_pm":180,"pollution_scale_mg":25000},
 "lele":{"initial_g":540,"appetite_pm":48,"growth_pm":370,"attenuation_pm":160,"pollution_scale_mg":30000},
 "gabus":{"initial_g":600,"appetite_pm":38,"growth_pm":350,"attenuation_pm":150,"pollution_scale_mg":30000},
 "gurame":{"initial_g":720,"appetite_pm":30,"growth_pm":320,"attenuation_pm":170,"pollution_scale_mg":26000},
 "nila":{"initial_g":540,"appetite_pm":40,"growth_pm":360,"attenuation_pm":175,"pollution_scale_mg":28000}
}
const METABOLIC_WASTE_PM:int=400
func pm(amount:int,ratio:int)->int:
 # Products are much smaller than 2^53 under MAX_DAYS and S18 fixed doses.
 return floori(float(amount*ratio)/1000.)
func empty_cell(id:String)->Dictionary:
 var initial:int=int(PROFILE[id].initial_g)*MG_PER_G
 return {"species":id,"sample_count":SAMPLE_COUNT,"modeled_initial_biomass_mg":initial,"modeled_biomass_mg":initial,"closed_offered_mg":0,"modeled_intake_mg":0,"uneaten_mg":0,"growth_mg":0,"metabolic_mg":0,"pollution_generated_mg":0,"nonpolluting_export_mg":0,"pollution_removed_mg":0,"pollution_load_mg":0,"water_quality_index_pm":1000,"pending_today_offered_mg":0}
func water_index(load_mg:int,profile:Dictionary)->int:
 return clampi(1000-floori(float(load_mg*1000)/float(profile.pollution_scale_mg)),0,1000)
func decay(cell:Dictionary,profile:Dictionary,days:int)->void:
 # Purely numerical removal/clearance, not gate flow. Integer floor on
 # remaining mass plus exact delta ensures conservation and eventual zero.
 var left:int=days
 while left>0 and int(cell.pollution_load_mg)>0:
  var prior:int=int(cell.pollution_load_mg)
  var next:int=pm(prior,1000-int(profile.attenuation_pm))
  cell.pollution_load_mg=next
  cell.pollution_removed_mg+=prior-next
  left-=1
 cell.water_quality_index_pm=water_index(int(cell.pollution_load_mg),profile)
func consume_day(cell:Dictionary,profile:Dictionary,offer_mg:int)->void:
 # Water stress directly affects modeled appetite. No growth if no intake.
 # A floor of 250 permille is intentionally a gameplay simplification.
 var appetite:int=pm(int(cell.modeled_biomass_mg),int(profile.appetite_pm))
 appetite=pm(appetite,maxi(250,int(cell.water_quality_index_pm)))
 var intake:int=mini(offer_mg,appetite)
 var uneaten:int=offer_mg-intake
 var gain:int=pm(intake,int(profile.growth_pm))
 var metabolic:int=intake-gain
 var pollution:int=uneaten+pm(metabolic,METABOLIC_WASTE_PM)
 var export:int=metabolic-pm(metabolic,METABOLIC_WASTE_PM)
 cell.closed_offered_mg+=offer_mg
 cell.modeled_intake_mg+=intake
 cell.uneaten_mg+=uneaten
 cell.growth_mg+=gain
 cell.modeled_biomass_mg+=gain
 cell.metabolic_mg+=metabolic
 cell.pollution_generated_mg+=pollution
 cell.pollution_load_mg+=pollution
 cell.nonpolluting_export_mg+=export
 cell.water_quality_index_pm=water_index(int(cell.pollution_load_mg),profile)
func conserved(cell:Dictionary)->bool:
 return int(cell.closed_offered_mg)==int(cell.modeled_intake_mg)+int(cell.uneaten_mg) and int(cell.modeled_intake_mg)==int(cell.growth_mg)+int(cell.metabolic_mg) and int(cell.closed_offered_mg)==int(cell.growth_mg)+int(cell.pollution_generated_mg)+int(cell.nonpolluting_export_mg) and int(cell.pollution_generated_mg)==int(cell.pollution_load_mg)+int(cell.pollution_removed_mg) and int(cell.modeled_biomass_mg)==int(cell.modeled_initial_biomass_mg)+int(cell.growth_mg) and int(cell.water_quality_index_pm)>=0 and int(cell.water_quality_index_pm)<=1000
func project(start_day:int,current_day:int,offers:Dictionary)->Dictionary:
 # Input must be independently verified against S18 canonical transaction
 # receipts. No second ledger. No active-day consumption, as offers are
 # calendar-keyed and carry no wall-clock intake/timestamp information.
 if current_day<start_day or current_day-start_day>MAX_DAYS or offers.size()!=PROFILE.size():return {}
 var cells:Dictionary={}
 for id in PROFILE:
  if not offers.has(id) or not offers[id] is Dictionary:return {}
  var by_day:Dictionary=offers[id]
  var profile:Dictionary=PROFILE[id]
  var cell:Dictionary=empty_cell(id)
  var days:Array[int]=[]
  for d in by_day:
   if not d is int or int(d)<start_day or int(d)>current_day:return {}
   if not by_day[d] is int or int(by_day[d])<=0 or int(by_day[d])>36000:return {}
   days.append(int(d))
  days.sort()
  var cursor:int=start_day
  for d in days:
   if d==current_day:
    cell.pending_today_offered_mg=int(by_day[d]);continue
   decay(cell,profile,d-cursor+1)
   consume_day(cell,profile,int(by_day[d]))
   cursor=d+1
  decay(cell,profile,current_day-cursor)
  if not conserved(cell):return {}
  cells[id]=cell
 return {"model_version":VERSION,"start_day":start_day,"current_day":current_day,"closed_calendar_days":current_day-start_day,"cells":cells,"model_only":true,"biological_accuracy_claimed":false,"harvest_enabled":false}
