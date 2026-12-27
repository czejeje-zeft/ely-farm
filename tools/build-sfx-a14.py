"""Verified nonmusical CC0 sound effects, trimmed from public Freesound HQ previews.
No raw protected music, no authenticated downloads. Convert each actual recording
to mono one-shots for positional playback; preserve source license and hash.
"""
from pathlib import Path
import requests,re,hashlib,subprocess,json
import numpy as np
from scipy.ndimage import uniform_filter1d
from scipy.signal import find_peaks
ROOT=Path(__file__).resolve().parents[1]
CACHE=ROOT/'assets/foliage-cache/audio/sfx-a14';OUT=ROOT/'assets/source-sfx-a14'
CACHE.mkdir(parents=True,exist_ok=True);OUT.mkdir(exist_ok=True)
S=requests.Session();S.headers['User-Agent']='Mozilla/5.0 Ely Farm SFX research'
sources=[
 ('grass','Fission9',521587,'Six layered recorded boot steps on grass',5,.36),
 ('grass-extra','OwlStorm',151230,'Single grass footstep',1,.30),
 ('gravel','ohmypro',400704,'Farm gravel footsteps',5,.27),
 ('dirt','simonjeffery13',750796,'Outdoor dirt and gravel footstep recording',5,.30),
 ('wood','Rudmer_Rotteveel',502505,'Single wooden floor creak-footstep',1,.30),
 ('wood-extra','Rudmer_Rotteveel',502511,'Single wooden floor creak-footstep variation',1,.30),
 ('gate','BenParamoreAudio',839782,'Farm gate latch',1,.25),
 ('metal','ValentinPetiteau',624489,'Metal tin handling pickup put down',4,.40),
]
sr=24000;records=[];source_records=[]
for group,author,id,description,max_num,min_sep in sources:
 page=f'https://freesound.org/people/{author}/sounds/{id}/'
 response=S.get(page,timeout=30);response.raise_for_status();html=response.text
 assert 'Creative Commons 0' in html or 'creativecommons.org/publicdomain/zero/1.0' in html,(id,'license unavailable')
 match=re.search(r'https://cdn\.freesound\.org/previews/[^"\s<>]+-hq\.mp3',html)
 assert match,id
 url=match.group();f=CACHE/f'{id}.mp3'
 if not f.exists():
  rr=S.get(url,timeout=45);rr.raise_for_status();assert len(rr.content)>1800;f.write_bytes(rr.content)
 raw=subprocess.check_output(['ffmpeg','-v','error','-i',str(f),'-ac','1','-ar',str(sr),'-af','highpass=f=65','-f','f32le','pipe:1'])
 signal=np.frombuffer(raw,dtype='<f4').astype(float)
 rms=np.sqrt(np.maximum(0,uniform_filter1d(signal*signal,size=int(sr*.014))))
 hop=120;env=rms[::hop];peak=float(env.max())
 if max_num==1:
  active=np.flatnonzero(env>peak*.06)
  intervals=[(max(0,int(active[0]*hop-.035*sr)),min(len(signal),int(active[-1]*hop+.13*sr)))]
 else:
  peaks,_=find_peaks(env,height=peak*.12,distance=round(min_sep*sr/hop),prominence=peak*.07)
  strongest=sorted(peaks,key=lambda k:env[k],reverse=True)[:max_num];strongest=sorted(strongest)
  intervals=[]
  for j,k in enumerate(strongest):
   left=k
   while left>0 and env[left]>max(env[k]*.095,peak*.034) and k-left<.16*sr/hop:left-=1
   right=k
   while right<len(env)-1 and env[right]>max(env[k]*.065,peak*.024) and right-k<.45*sr/hop:right+=1
   a=max(0,round(left*hop-.025*sr));z=min(len(signal),round(right*hop+.06*sr))
   if j>0:a=max(a,int((strongest[j-1]+k)*hop*.5))
   if j<len(strongest)-1:z=min(z,int((k+strongest[j+1])*hop*.5))
   if z-a>=.06*sr:intervals.append((a,z))
 assert intervals,(group,'no impulses')
 source_records.append({'group':group,'page':page,'source_url':url,'source_sha256':hashlib.sha256(f.read_bytes()).hexdigest(),'source_duration_s':len(signal)/sr,'source_license':'CC0 1.0','author':author,'description':description,'source_type':'official public high quality preview MP3, not authenticated original WAV'})
 for j,(a,z) in enumerate(intervals):
  clip=signal[a:z].copy();clip-=clip.mean()
  # Fade edges and normalize to a comfortable headroom; runtime volume mixes.
  n=min(round(sr*.012),len(clip)//4)
  clip[:n]*=np.linspace(0,1,n);clip[-n:]*=np.linspace(1,0,n)
  clip*=.65/max(np.max(abs(clip)),.001)
  target=OUT/f'{group}-{j+1:02d}.wav'
  subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(sr),'-ac','1','-i','pipe:0','-c:a','pcm_s16le',str(target)],input=clip.astype('<f4').tobytes(),check=True)
  records.append({'file':target.name,'group':group,'source_id':id,'start_s':a/sr,'end_s':z/sr,'duration_s':len(clip)/sr,'peak_dbfs':20*np.log10(max(np.max(abs(clip)),1e-6)),'rms_dbfs':20*np.log10(max(np.sqrt(np.mean(clip*clip)),1e-6)),'sha256':hashlib.sha256(target.read_bytes()).hexdigest()})
 print('SFX_SOURCE',group,id,'segments',[(round(a/sr,3),round(z/sr,3)) for a,z in intervals],flush=True)
(OUT/'manifest.json').write_text(json.dumps({'license':'CC0','no_music':True,'sources':source_records,'files':records},indent=2))
print('SFX_WAV_COUNT',len(records))
