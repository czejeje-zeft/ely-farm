from pathlib import Path
import requests,re,json,hashlib,subprocess
import numpy as np
R=Path(__file__).resolve().parents[1];out=R/'assets/source-workshop-a17/audio';out.mkdir(parents=True,exist_ok=True);cache=R/'assets/foliage-cache/workshop-a17/audio';cache.mkdir(parents=True,exist_ok=True)
s=requests.Session();s.headers['User-Agent']='Mozilla/5.0 Ely Farm nonmusical Foley';rate=24000;records=[]
for name,author,id,loop in [('rollup-open','FOSSarts',761943,False),('rollup-close','FOSSarts',761942,False),('drillpress-idle','ldezem',386179,True),('tractor-idle','kyles',637883,True)]:
 page=f'https://freesound.org/people/{author}/sounds/{id}/';r=s.get(page,timeout=35);r.raise_for_status();assert 'Creative Commons 0' in r.text or 'creativecommons.org/publicdomain/zero/1.0' in r.text
 match=re.search(r'https://cdn\.freesound\.org/previews/[^"\s<>]+-hq\.mp3',r.text);assert match,id;url=match.group();src=cache/f'{id}.mp3'
 if not src.exists():r=s.get(url,timeout=50);r.raise_for_status();src.write_bytes(r.content)
 raw=subprocess.check_output(['ffmpeg','-v','error','-i',str(src),'-ac','1','-ar',str(rate),'-af','highpass=f=35','-f','f32le','pipe:1']);a=np.frombuffer(raw,dtype='<f4').astype(float);a-=a.mean()
 if loop:
  # A stable middle section of the nonmusical machine recording; join with
  # equal-power short crossfade to reduce loop clicks, not music arrangement.
  start=int(len(a)*.20);end=int(len(a)*.80);clip=a[start:end].copy();n=min(int(rate*.16),len(clip)//5);w=np.linspace(0,1,n);clip[:n]=clip[:n]*np.sin(w*np.pi/2)+clip[-n:]*np.cos(w*np.pi/2);clip=clip[:-n]
 else:
  start=0;end=len(a);clip=a.copy();n=min(int(rate*.02),len(clip)//5);clip[:n]*=np.linspace(0,1,n);clip[-n:]*=np.linspace(1,0,n)
 clip*=.58/max(.001,np.abs(clip).max());dest=out/(name+'.wav');subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(rate),'-ac','1','-i','pipe:0','-c:a','pcm_s16le',str(dest)],input=clip.astype('<f4').tobytes(),check=True)
 records.append({'asset':name,'file':dest.name,'license':'CC0 1.0','page':page,'author':author,'source_url':url,'source_sha256':hashlib.sha256(src.read_bytes()).hexdigest(),'sha256':hashlib.sha256(dest.read_bytes()).hexdigest(),'loop':loop,'duration_s':len(clip)/rate,'source_type':'official public high quality preview MP3, nonmusical machine sound','start_s':start/rate,'end_s':end/rate});print('WORKSHOP_SFX',name,len(clip)/rate,flush=True)
(out/'manifest.json').write_text(json.dumps({'files':records,'no_music':True},indent=2)+'\n',encoding='utf-8')
