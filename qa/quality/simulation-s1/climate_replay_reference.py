"""Deterministic ERA5 weather replay. Private ELY Farm candidate, not future forecast."""
import datetime as dt, hashlib, calendar, json, math, pathlib, struct
P=pathlib.Path(__file__).resolve().parent
BANK=P/'era5-rasau-jaya-2020-2024.le18'
GUARD=P/'era5-rasau-jaya-2025-guard.json'
RAW=BANK.read_bytes()
assert hashlib.sha256(RAW).hexdigest()=='670729451f343a3de9d0e951ddc36d3ae06508ce60818d73650621f36bee6e70'
guardraw=GUARD.read_bytes()
assert hashlib.sha256(guardraw).hexdigest()=='98b8a0b92e21f88d13295377ce6ea7ef4df0dacbdc8c095c09e97abc382c4730'
guard=json.loads(guardraw)
assert guard['latitude']==-.25 and guard['longitude']==109.25 and guard['utc_offset_seconds']==25200 and guard['hourly']['time'][0]=='2025-01-01T00:00'
START=dt.datetime(2020,1,1);ROWS=43848
SCAL=(10,1,10,1,100,1,100,1,10)
KEYS=('temperature_2m','relative_humidity_2m','rain','cloud_cover','wind_speed_10m','wind_direction_10m','wind_gusts_10m','shortwave_radiation','pressure_msl')
assert len(RAW)==ROWS*18
GUARD_ROW=tuple(float(guard['hourly'][k][0]) for k in KEYS)
SPEED=10.0

def source_year(y,seed=0):
    """Exact historical year if available, else calendar-compatible replay; no Feb29 dropping.
       Stable SHA-256 over ASCII decimal seed and year, first 4 digest bytes LE."""
    if 2020<=y<=2024:return y
    years=[2020,2024] if calendar.isleap(y) else [2021,2022,2023]
    digest=hashlib.sha256(f'ely-era5-v1|{int(seed)}|{y}'.encode('ascii')).digest()
    return years[int.from_bytes(digest[:4],'little')%len(years)]

def source_index(local,seed=0):
    assert local.tzinfo is None, 'Use naive nominal UTC+7 Gregorian game local time'
    hour=local.replace(minute=0,second=0,microsecond=0)
    source=hour.replace(year=source_year(hour.year,seed))
    i=int((source-START).total_seconds()/3600)
    assert 0<=i<ROWS
    return i,source

def row(i):
    if i==ROWS:return dict(zip(KEYS,GUARD_ROW))
    assert 0<=i<ROWS
    return {k:v/s for k,v,s in zip(KEYS,struct.unpack_from('<h8H',RAW,i*18),SCAL)}

def wind_to(v,deg):
    theta=math.radians(deg)
    return -math.sin(theta)*v,math.cos(theta)*v

def sample(local,seed=0):
    i,source=source_index(local,seed)
    f=(local.minute*60+local.second+local.microsecond/1e6)/3600
    a=row(i)
    next_local=local.replace(minute=0,second=0,microsecond=0)+dt.timedelta(hours=1)
    j,next_source=source_index(next_local,seed)
    b=row(j)
    # Exact preceding-hour accumulations for the mapped source hour: source i+1, not mapped next year's i.
    end=row(i+1)
    blend=lambda k:a[k]+(b[k]-a[k])*f
    ax,az=wind_to(a['wind_speed_10m'],a['wind_direction_10m'])
    bx,bz=wind_to(b['wind_speed_10m'],b['wind_direction_10m'])
    wx,wz=ax+(bx-ax)*f,az+(bz-az)*f
    speed=math.hypot(wx,wz)
    bearing=(math.degrees(math.atan2(-wx,wz))%360) if speed>1e-8 else None
    return dict(local=local.isoformat(),source_hour_local=source.isoformat(),next_source_hour_local=next_source.isoformat(),
                source_index=i,next_source_index=j,seed=seed,replay=(local.year!=source.year),
                source_year_splice=(j!=i+1),rain_guard_used=(i+1==ROWS),
                temp_C=blend('temperature_2m'),rh_pct=blend('relative_humidity_2m'),
                cloud_pct=blend('cloud_cover'),pressure_hpa=blend('pressure_msl'),
                wind_to_east_ms=wx,wind_to_south_ms=wz,sustained_wind_ms=speed,
                wind_from_deg=bearing,rain_mm_per_game_hour=end['rain'],
                rain_mm_per_game_second=end['rain']/3600,solar_mean_w_m2=end['shortwave_radiation'],
                preceding_hour_gust_max_ms=end['wind_gusts_10m'],
                note='historical ERA5 replay not current or future weather')

def advance(local,real_delta_s,paused=False):
    assert real_delta_s>=0
    return local+dt.timedelta(seconds=(0 if paused else real_delta_s*SPEED))

# Verification across exact historical dates, 200-year replay years, all 43848 records.
def test():
    for i in range(ROWS):
        d=START+dt.timedelta(hours=i)
        assert source_index(d)==(i,d)
        s=sample(d)
        assert s['rain_mm_per_game_hour']==row(i+1)['rain']
        assert s['temp_C']==row(i)['temperature_2m']
    for seed in [0,1,42,123456,-1]:
        for y in range(1900,2101):
            for m,d in [(1,1),(2,28),(3,1),(12,31)] + ([(2,29)] if calendar.isleap(y) else []):
                date=dt.datetime(y,m,d,23)
                ix,src=source_index(date,seed)
                assert src.month==m and src.day==d and src.hour==23
                assert calendar.isleap(src.year)==calendar.isleap(y)
                assert source_index(date,seed)==source_index(date,seed)
    # Adjacent hourly datetimes around leap, midnight and guard boundary; pause does not advance.
    assert advance(dt.datetime(2024,2,28,23,59,55),1)==dt.datetime(2024,2,29,0,0,5)
    assert advance(dt.datetime(2100,2,28,23,59,55),1)==dt.datetime(2100,3,1,0,0,5)
    assert advance(dt.datetime(2024,12,31,23,59,55),1)==dt.datetime(2025,1,1,0,0,5)
    assert advance(START,8640)==dt.datetime(2020,1,2) and advance(START,60,True)==START
    g=sample(dt.datetime(2024,12,31,23,59,59))
    assert g['rain_guard_used'] and g['rain_mm_per_game_hour']==GUARD_ROW[2]
    # Circular bearing blend of 359/1 behaves N not S.
    a=wind_to(1,359);b=wind_to(1,1);assert abs((a[0]+b[0])/2)<1e-8 and (a[1]+b[1])/2>.99
    # Exact accumulated source rain over sub-hour game ticks.
    heavy=max(range(ROWS),key=lambda i:row(i+1)['rain'])
    v=sample(START+dt.timedelta(hours=heavy))['rain_mm_per_game_second']
    assert abs(sum(v*10 for _ in range(360))-row(heavy+1)['rain'])<1e-8
    points=[dt.datetime(2020,1,1,13,30),dt.datetime(2024,12,31,23,59,59),dt.datetime(2027,7,3,13,12,34),dt.datetime(2028,2,29,14,30)]
    proof=dict(pass_=True,exact_historical_rows=ROWS,checked_replay_years=201,seed_count=5,clock_10x=True,leap_rollover=True,guard_local='2025-01-01T00:00:00',guard_first_row=dict(zip(KEYS,GUARD_ROW)),sample_records=[sample(d,42) for d in points])
    (P/'contract-qa.json').write_text(json.dumps(proof,indent=2)+'\n')
    print('ERA5_CLIMATE_REPLAY_CONTRACT_PASS',ROWS,'historical rows / 201 calendar years / 5 seeds')
if __name__=='__main__':test()
