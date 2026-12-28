extends RefCounted
## Truncated harmonic lunar ephemeris, not a precision almanac. Mean ecliptic
## of date + major lunar perturbations, WGS84 topocentric parallax. Validation
## against actual NASA/JPL Horizons DE441 (airless) in qa/quality/M6/lunar-a110.
## USNO horizon conversion: https://aa.usno.navy.mil/faq/alt_az
const Solar=preload("res://solar_position_a109.gd")
const LR=[
 [0,0,1,0,6288774,-20905355],[2,0,-1,0,1274027,-3699111],[2,0,0,0,658314,-2955968],[0,0,2,0,213618,-569925],[0,1,0,0,-185116,48888],[0,0,0,2,-114332,-3149],[2,0,-2,0,58793,246158],[2,-1,-1,0,57066,-152138],[2,0,1,0,53322,-170733],[2,-1,0,0,45758,-204586],[0,1,-1,0,-40923,-129620],[1,0,0,0,-34720,108743],[0,1,1,0,-30383,104755],[2,0,0,-2,15327,10321],[0,0,1,2,-12528,0],[0,0,1,-2,10980,79661],[4,0,-1,0,10675,-34782],[0,0,3,0,10034,-23210],[4,0,-2,0,8548,-21636],[2,1,-1,0,-7888,24208],[2,1,0,0,-6766,30824],[1,0,-1,0,-5163,-8379],[1,1,0,0,4987,-16675],[2,-1,1,0,4036,-12831],[2,0,2,0,3994,-10445],[4,0,0,0,3861,-11650],[2,0,-3,0,3665,14403],[0,1,-2,0,-2689,-7003],[2,0,-1,2,-2602,0],[2,-1,-2,0,2390,10056]]
const B=[
 [0,0,0,1,5128122],[0,0,1,1,280602],[0,0,1,-1,277693],[2,0,0,-1,173237],[2,0,-1,1,55413],[2,0,-1,-1,46271],[2,0,0,1,32573],[0,0,2,1,17198],[2,0,1,-1,9266],[0,0,2,-1,8822],[2,-1,0,-1,8216],[2,0,-2,-1,4324],[2,0,1,1,4200],[2,1,0,-1,-3359],[2,-1,-1,1,2463],[2,-1,0,1,2211],[2,-1,-1,-1,2065],[0,1,-1,-1,-1870],[4,0,-1,-1,1828],[0,1,0,1,-1794],[0,0,0,3,-1749],[0,1,-1,1,-1565],[1,0,0,1,-1491],[0,1,1,1,-1475],[0,1,1,-1,-1410]]
static func arc(d:float)->float:return deg_to_rad(fposmod(d,360.))
static func equatorial_world(ra:float,dec:float,sidereal:float,phi:float)->Vector3:
 var h:=sidereal-ra
 return Vector3(-cos(dec)*sin(h),sin(phi)*sin(dec)+cos(phi)*cos(dec)*cos(h),-(cos(phi)*sin(dec)-sin(phi)*cos(dec)*cos(h)))
static func calculate(local_unix:float,sun_direction:Vector3,lat:float=Solar.LAT,lon:float=Solar.LON,timezone:float=Solar.UTC_HOURS)->Dictionary:
 var jd:=2440587.5+(local_unix-timezone*3600.)/86400.
 # TT-UT about one minute in present era; modest bounded estimate, no future
 # precision claim. Angle errors validated across representative epochs.
 var y:float=Time.get_datetime_dict_from_unix_time(floori(local_unix)).year
 var delta_t:=maxf(0.,64.7+.42*(y-2000.)+.005*(y-2000.)*(y-2000.))
 var t:float=(jd+delta_t/86400.-2451545.)/36525.;var t2:=t*t;var t3:=t2*t;var t4:=t3*t
 var lp:=arc(218.3164477+481267.88123421*t-.0015786*t2+t3/538841.-t4/65194000.)
 var d:=arc(297.8501921+445267.1114034*t-.0018819*t2+t3/545868.-t4/113065000.)
 var m:=arc(357.5291092+35999.0502909*t-.0001536*t2+t3/24490000.)
 var mp:=arc(134.9633964+477198.8675055*t+.0087414*t2+t3/69699.-t4/14712000.)
 var f:=arc(93.2720950+483202.0175233*t-.0036539*t2-t3/3526000.+t4/863310000.)
 var e:=1.-.002516*t-.0000074*t2;var a1:=arc(119.75+131.849*t);var a2:=arc(53.09+479264.290*t);var a3:=arc(313.45+481266.484*t)
 var sl:=3958.*sin(a1)+1962.*sin(lp-f)+318.*sin(a2);var sr:float=0.;var sb:float=-2235.*sin(lp)+382.*sin(a3)+175.*sin(a1-f)+175.*sin(a1+f)+127.*sin(lp-mp)-115.*sin(lp+mp)
 for r in LR:
  var angle:float=r[0]*d+r[1]*m+r[2]*mp+r[3]*f;var factor:=pow(e,abs(r[1]));sl+=r[4]*factor*sin(angle);sr+=r[5]*factor*cos(angle)
 for r in B:
  var angle:float=r[0]*d+r[1]*m+r[2]*mp+r[3]*f;sb+=r[4]*pow(e,abs(r[1]))*sin(angle)
 var lambda:=lp+deg_to_rad(sl/1000000.);var beta:=deg_to_rad(sb/1000000.);var distance:=385000.56+sr/1000.;var eps:=deg_to_rad(23.439291111-.013004167*t-.000000164*t2+.000000504*t3)
 var eq:=Vector3(cos(beta)*cos(lambda),cos(beta)*sin(lambda)*cos(eps)-sin(beta)*sin(eps),cos(beta)*sin(lambda)*sin(eps)+sin(beta)*cos(eps))
 var ra:=atan2(eq.y,eq.x);var dec:=asin(clampf(eq.z,-1.,1.));var tu:float=(jd-2451545.)/36525.
 var sidereal:=arc(280.46061837+360.98564736629*(jd-2451545.)+.000387933*tu*tu-tu*tu*tu/38710000.+lon);var phi:=deg_to_rad(lat)
 var moon:=equatorial_world(ra,dec,sidereal,phi)*distance
 # Observer ellipsoid vector projected into local horizon coordinates.
 var e2:=.00669437999014;var n:=6378.137/sqrt(1.-e2*sin(phi)*sin(phi));var observer_up:=n*(1.-e2*sin(phi)*sin(phi));var observer_north:float=-n*e2*sin(phi)*cos(phi)
 moon-=Vector3(0.,observer_up,-observer_north);var dist:=moon.length();var direction:=moon/dist
 var phase:=clampf((1.-direction.dot(sun_direction.normalized()))*.5,0.,1.)
 # Approximate axial pole (IAU mean J2000 pole), projected on actual disk.
 # Libration neglected; disk location/terminator use full topocentric vector.
 var pole:=equatorial_world(arc(269.9949+.0031*t),deg_to_rad(66.5392+.013*t),sidereal,phi);var north:Vector3=(pole-direction*pole.dot(direction)).normalized()
 return {"direction":direction,"elevation_deg":rad_to_deg(asin(clampf(direction.y,-1.,1.))),"azimuth_deg":fposmod(rad_to_deg(atan2(direction.x,-direction.z)),360.),"distance_km":dist,"angular_radius_rad":asin(1737.4/dist),"illumination_fraction":phase,"disk_north":north,"nominal_local_unix":local_unix,"model":"truncated lunar harmonics, WGS84 topocentric parallax, airless; approximate epoch/phase, no libration/refraction/eclipse"}
static func light_estimate(moon:Dictionary,solar:Dictionary,sample:Dictionary)->Dictionary:
 var cloud:=clampf(float(sample.get("cloud_cover_pct",100.*float(sample.get("cloud",0.))))/100.,0.,1.)
 var phase:float=moon.illumination_fraction;var elevation:float=moon.elevation_deg;var sun_el:float=solar.elevation_deg
 var horizon:=smoothstep(0.,6.,elevation);var night:=1.-smoothstep(-12.,-6.,sun_el);var phase_light:=phase*phase
 # Physically weak approximate display energy. No daytime moon directional,
 # one source handoff happens only when Sun is below horizon, at zero energy.
 var energy:=.0018*phase_light*pow(1.-cloud,2.)*horizon*night
 var disk_visibility:=smoothstep(.003,.012,phase)*smoothstep(-.25,.35,elevation)*pow(1.-cloud,1.7)
 return {"energy":energy,"disk_visibility":disk_visibility,"phase_factor":phase_light,"night_factor":night,"cloud_factor":pow(1.-cloud,2.),"horizon_factor":horizon,"moon_primary":sun_el< -6.0 and energy>0.,"note":"bounded display approximation, not measured lux or DNI"}

