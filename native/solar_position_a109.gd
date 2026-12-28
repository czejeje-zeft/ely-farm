extends RefCounted
## Approximate geometric solar position from NOAA general equations.
## Source https://gml.noaa.gov/grad/solcalc/solareqns.PDF
## Nominal simulation local calendar (not ERA5 historical replay year).
const LAT:float=-.25
const LON:float=109.25
const UTC_HOURS:float=7.
static func leap(y:int)->bool:return y%4==0 and (y%100!=0 or y%400==0)
static func day_of_year(y:int,m:int,d:int)->int:
 var months:=[31,29 if leap(y) else 28,31,30,31,30,31,31,30,31,30,31]
 assert(m>=1 and m<=12 and d>=1 and d<=months[m-1])
 var result:=d
 for i in range(m-1):result+=months[i]
 return result
static func calculate(local_unix:float,lat:float=LAT,lon:float=LON,timezone:float=UTC_HOURS)->Dictionary:
 var dt:=Time.get_datetime_dict_from_unix_time(floori(local_unix))
 var y:int=dt.year;var doy:=day_of_year(y,dt.month,dt.day)
 var minute:float=float(dt.hour)*60.+float(dt.minute)+(float(dt.second)+fposmod(local_unix,1.))/60.
 var gamma:float=TAU/float(366 if leap(y) else 365)*(float(doy)-1.+(minute/60.-12.)/24.)
 var eot:float=229.18*(.000075+.001868*cos(gamma)-.032077*sin(gamma)-.014615*cos(2.*gamma)-.040849*sin(2.*gamma))
 var dec:float=.006918-.399912*cos(gamma)+.070257*sin(gamma)-.006758*cos(2.*gamma)+.000907*sin(2.*gamma)-.002697*cos(3.*gamma)+.00148*sin(3.*gamma)
 var tst:float=fposmod(minute+eot+4.*lon-60.*timezone,1440.)
 var ha:float=deg_to_rad(tst/4.-180.)
 var phi:=deg_to_rad(lat)
 var east:float=-cos(dec)*sin(ha)
 var north:float=cos(phi)*sin(dec)-sin(phi)*cos(dec)*cos(ha)
 var up:float=sin(phi)*sin(dec)+cos(phi)*cos(dec)*cos(ha)
 var vector:=Vector3(east,up,-north).normalized()
 var elev:float=asin(clampf(vector.y,-1.,1.))
 var az:float=fposmod(rad_to_deg(atan2(east,north)),360.)
 return {"nominal_local_unix":local_unix,"calendar":dt,"day_of_year":doy,"equation_time_min":eot,"declination_deg":rad_to_deg(dec),"hour_angle_deg":rad_to_deg(ha),"true_solar_min":tst,"elevation_rad":elev,"elevation_deg":rad_to_deg(elev),"azimuth_deg":az,"sun_direction_world":vector,"geometric_above_horizon":vector.y>0.,"model_latitude":lat,"model_longitude":lon,"timezone_utc_hours":timezone,"approximation":"NOAA fractional-year geometric solar position; no atmospheric refraction or measured DNI"}
static func light_basis(vector:Vector3)->Basis:
 var z:=vector.normalized()
 var ref:=Vector3.UP if absf(z.dot(Vector3.UP))<.999 else Vector3.FORWARD
 var x:=ref.cross(z).normalized()
 var y:=z.cross(x).normalized()
 return Basis(x,y,z)
static func pole_shadow(vector:Vector3,height:float)->Vector2:
 if vector.y<=.0001:return Vector2(INF,INF)
 return Vector2(-vector.x,-vector.z)*height/vector.y
static func decorate(sample:Dictionary)->Dictionary:
 assert(sample.has("nominal_local_unix") and sample.has("calendar"))
 var out:=sample.duplicate(true)
 var solar:=calculate(float(sample.nominal_local_unix))
 var elev:float=solar.elevation_rad
 out["legacy_elevation"]=sample.get("elevation",0.);out["solar"]=solar
 out["elevation"]=elev
 out["daylight"]=smoothstep(-.13,.24,elev)
 out["twilight"]=1.-smoothstep(0.,.42,absf(elev))
 return out
static func beam(sample:Dictionary,solar:Dictionary)->Dictionary:
 var vector:Vector3=solar.sun_direction_world
 var cloud:=clampf(float(sample.get("cloud_cover_pct",100.*float(sample.get("cloud",0.))))/100.,0.,1.)
 var ghi:=maxf(0.,float(sample.get("solar_wm2",0.)))
 # GHI is horizontal total radiation, not measured DNI. Bounded visual
 # estimate only, with strong cloud attenuation and zero direct at night.
 var apparent_beam:=clampf(ghi/maxf(100.,1000.*maxf(0.,vector.y)),0.,1.1)
 var cloud_visibility:=lerpf(.04,1.,pow(1.-cloud,1.5))
 var horizon:=smoothstep(0.,.05,vector.y)
 var energy:=.90*apparent_beam*cloud_visibility*horizon
 return {"energy":energy,"ghi_wm2":ghi,"cloud_fraction":cloud,"cloud_visibility":cloud_visibility,"approx_beam_scale":apparent_beam,"horizon_factor":horizon,"disk_visibility":pow(1.-cloud,2.)*horizon*clampf(apparent_beam,0.,1.),"note":"visual direct-light estimate from GHI and cloud fraction, not observed DNI"}
