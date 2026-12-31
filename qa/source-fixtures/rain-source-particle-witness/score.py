from pathlib import Path
import json,hashlib,math
import numpy as np
from PIL import Image
p=Path('out')
proof=json.loads((p/'proof.json').read_text())
assert proof['source_only'] and proof['actual_native'] and not proof['actual_estate']
assert proof['original_source_replay'] and proof['actual_historical_weather']['source_data_verified']
assert proof['renderer']=='gl_compatibility' and proof['msaa']==0
assert abs(proof['source_fog_density']-.0008773894986104987)<1e-8 and proof['same_source_fog_all_frames']
assert proof['source_config_restored'] and proof['process_mode_restored'] and proof['camera_restored']
frames=proof['frame_records'];assert len(frames)==6
assert [i['frame'] for i in frames]==['01-frozen-home','02-frozen-home-later','03-live-home-steady','04-live-home-later','05-live-home-centered','06-live-moving-exterior']
assert all(not f['director_can_process'] for f in frames)
assert not frames[0]['can_process'] and not frames[1]['can_process'] and all(f['can_process'] for f in frames[2:])
assert frames[1]['elapsed_ms']-frames[0]['elapsed_ms']>=400
assert frames[2]['elapsed_ms']-proof['active_enable_ms']>=1640
assert frames[3]['elapsed_ms']-frames[2]['elapsed_ms']>=400
assert frames[5]['elapsed_ms']-proof['moving_field_enable_ms']>=1640
assert all(f['source_config']['amount']==104 and f['source_config']['local_coords']==False for f in frames)
assert all(f['source_config']['direction']==frames[0]['source_config']['direction'] and f['source_config']['velocity']==[9.5,13.0] and f['source_config']['gravity']==[0.0,-4.0,0.0] for f in frames)
assert all(f['source_config']==frames[0]['source_config'] and f['source_weather']==frames[0]['source_weather'] for f in frames[:5])
assert all(f['camera']==frames[0]['camera'] for f in frames[:4])
assert np.allclose(frames[0]['camera'],[-69.44052,1.616868,-77.75],rtol=0,atol=1e-4)
assert np.allclose(frames[0]['source_config']['position'],[-74.65,6.59,-84],rtol=0,atol=1e-4)
assert np.allclose(frames[0]['source_config']['box_extents'],[3,.7,3.15],rtol=0,atol=1e-5)
assert np.allclose(frames[5]['source_config']['box_extents'],[8,3,8],rtol=0,atol=1e-5)
assert np.allclose(frames[5]['source_config']['position'],np.array(frames[5]['subject'])+[0,7.8,0],rtol=0,atol=1e-4)
def arr(i):
    f=p/(frames[i]['frame']+'.png')
    a=np.asarray(Image.open(f).convert('RGB'))
    assert a.shape==(700,1280,3)
    return a
images=[arr(i) for i in range(6)]
def delta(i,j):
    a,b=images[i],images[j];return int(np.any(a!=b,axis=2).sum())
def streak_proxy(a):
    # Uniform neutral diagnostic floor + backdrop, not a semantic rain segmentation.
    # Row median removes background; ignore broad transitions (horizon).
    base=np.median(a,axis=1,keepdims=True)
    m=np.max(np.abs(a.astype(float)-base),axis=2)>3
    m[m.mean(axis=1)>.25]=False
    return int(m.sum())
frozen_delta=delta(0,1);live_delta=delta(2,3)
frozen_aabb_equal=frames[0]['world_particle_aabb']==frames[1]['world_particle_aabb']
live_aabb_changed=frames[2]['world_particle_aabb']!=frames[3]['world_particle_aabb']
counts=[streak_proxy(a) for a in images]
# Source diagnosis fail closed: disabled native source must remain static; advancing
# source must change actual AABB or raster, and a real native center witness visible.
assert frozen_delta==0 and frozen_aabb_equal, 'Frozen source did not remain exact in native readback'
assert live_aabb_changed or live_delta>0, 'No actual native source advance witnessed'
assert counts[4]>0, 'No visible native centered source particle evidence'
a=frames[2]['source_config'];c=frames[2]['camera']
outside=[max(0.,abs(c[k]-a['position'][k])-a['box_extents'][k]) for k in (0,2)]
d=np.array(a['direction']);d/=np.linalg.norm(d)
drift=[float(d[0]*a['velocity'][0]),float(d[0]*a['velocity'][1])]
record={'source_only':True,'actual_estate_acceptance':False,'frozen_source_pixel_delta_count':frozen_delta,'frozen_source_aabb_equal':frozen_aabb_equal,'active_source_pixel_delta_count':live_delta,'active_source_aabb_changed':live_aabb_changed,'source_home_camera_outside_box_xz_m':outside,'original_native_source_streak_proxy_pixels':counts,'source_aabb_min_y_m':[f['world_particle_aabb']['position'][1] for f in frames],'source_analytic_initial_east_drift_mps_range':drift,'source_analytic_initial_south_drift_mps':0.0,'actual_ERA5_wind_to_mps':[proof['actual_historical_weather']['wind_to_east_mps'],proof['actual_historical_weather']['wind_to_south_mps']],'source_config_restored':proof['source_config_restored'],'temporal_particle_positions_not_restored':True,'candidate_none':True,'candidate_authorization_needed':True,'manual_visual_review_required':True}
print(json.dumps(record,indent=2))
