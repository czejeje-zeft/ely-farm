"""CC0 field-recorded rain ambience, no music. Make a small seamless stereo loop."""
from pathlib import Path
import urllib.request,hashlib,json,subprocess,array,math
root=Path(__file__).resolve().parents[1]
cache=root/'assets/foliage-cache/audio';cache.mkdir(parents=True,exist_ok=True)
out=root/'assets/source-audio';out.mkdir(exist_ok=True)
url='https://upload.wikimedia.org/wikipedia/commons/b/b6/Light_Rain_Distant_Thunder_July_5th_2016.wav'
src=cache/'rain-field.wav'
if not src.exists():
    req=urllib.request.Request(url,headers={'User-Agent':'ELYFarm/0.4 educational native game; public domain environmental audio'})
    with urllib.request.urlopen(req,timeout=90) as r: b=r.read()
    assert b[:4]==b'RIFF' and len(b)>40000000
    src.write_bytes(b)
print('RAIN_RECORDING_SOURCE',src.stat().st_size,hashlib.sha256(src.read_bytes()).hexdigest(),flush=True)
raw=subprocess.check_output(['ffmpeg','-v','error','-ss','18','-t','29','-i',str(src),'-ac','2','-ar','44100','-f','f32le','pipe:1'])
a=array.array('f');a.frombytes(raw)
n=44100*2*2 # two seconds crossfade, stereo interleaved
assert len(a)>n*3
mix=array.array('f',a[n:-n])
for i in range(n):
    x=(i//2)/(n//2-1);w=.5-.5*math.cos(math.pi*x)
    mix.append(a[len(a)-n+i]*(1-w)+a[i]*w)
peak=max(abs(x) for x in mix);gain=min(.63/max(.0001,peak),2.0)
mix=array.array('f',(x*gain for x in mix))
target=out/'forest-rain-loop.ogg'
subprocess.run(['ffmpeg','-y','-v','error','-f','f32le','-ar','44100','-ac','2','-i','pipe:0','-af','acompressor=threshold=0.018:ratio=4:attack=6:release=150:makeup=3,loudnorm=I=-24:LRA=7:TP=-3','-ar','44100','-c:a','libvorbis','-q:a','4',str(target)],input=mix.tobytes(),check=True)
rec={'file':target.name,'source_page':'https://commons.wikimedia.org/wiki/File:Light_Rain_Distant_Thunder_July_5th_2016.wav','source_url':url,'author':'kvgarlic','license':'CC0 1.0','source_sha256':hashlib.sha256(src.read_bytes()).hexdigest(),'sha256':hashlib.sha256(target.read_bytes()).hexdigest(),'duration_seconds':len(mix)/88200,'note':'Rain layer from real Illinois forest recording; cut, two-second seam crossfade, resampled and gentle compression/loudness normalization. Not a recording of Kalimantan; no music.'}
(out/'manifest.json').write_text(json.dumps(rec,indent=2)+'\n')
print('RAIN_LOOP_READY',json.dumps(rec))
