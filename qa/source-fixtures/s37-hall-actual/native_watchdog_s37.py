"""Track real native phase/shot checkpoints; strictly bounded and no auto-retry."""
import argparse, json, pathlib, os, signal, subprocess, time
PFX=('S37_PROGRESS ','S37_PROGRESS CAPTURE ','S37_ACTUAL_NATIVE_HALL_QA_COMPLETE ')
TERMINAL=PFX[-1]
def run(out,cmd,total=1200,setup=360,shot=240,cleanup=45):
 out=pathlib.Path(out);assert out.is_dir() and len(cmd)>0
 path=out/'native.log';receipt=out/'watchdog.json';assert not path.exists() and not receipt.exists()
 started=time.monotonic();last=started;phase='startup';markers=[];failure=None;status=None;offset=0;pending=b''
 def read_events():
  nonlocal offset,pending,last,phase
  with path.open('rb') as f:f.seek(offset);chunk=f.read();offset=f.tell()
  lines=(pending+chunk).split(b'\n');pending=lines.pop()
  for line in lines:
   s=line.decode('utf8',errors='replace')
   if not s.startswith(PFX):continue
   # Never allow repeated identical markers to reset deadline.
   key=s.split(' {',1)[0]
   if key in {x['key'] for x in markers}:continue
   last=time.monotonic();phase=key;markers.append({'key':key,'seconds':round(last-started,3)})
   print(s,flush=True)
 with path.open('wb') as f:
  proc=subprocess.Popen(cmd,stdout=f,stderr=subprocess.STDOUT,start_new_session=True)
  try:
   while True:
    read_events()
    status=proc.poll()
    if status is not None:break
    now=time.monotonic()
    budget=cleanup if phase.startswith(TERMINAL) else (shot if phase.startswith(('S37_PROGRESS DRAW ','S37_PROGRESS REFLECTION_FACE ')) else setup)
    if now-started>=total:failure='total native budget reached';break
    if now-last>=budget:failure='no unique progress in '+str(budget)+'s after '+phase;break
    time.sleep(2)
   if failure is not None and status is None:
    os.killpg(proc.pid,signal.SIGTERM)
    try:status=proc.wait(timeout=10)
    except subprocess.TimeoutExpired:os.killpg(proc.pid,signal.SIGKILL);status=proc.wait(timeout=10)
   read_events()
  finally:
   if proc.poll() is None:
    os.killpg(proc.pid,signal.SIGTERM)
    try:proc.wait(timeout=10)
    except subprocess.TimeoutExpired:os.killpg(proc.pid,signal.SIGKILL);proc.wait(timeout=10)
 reported=[x['key'] for x in markers if x['key'].startswith(PFX[1])]
 sites=['living','vestibule','bedroom-threshold']
 baseline=['S37_PROGRESS CAPTURE night-'+s+'-baseline' for s in sites]
 full=baseline+['S37_PROGRESS CAPTURE night-'+s+'-'+v for v in ['candidate','restored'] for s in sites]
 extra=['S37_PROGRESS CAPTURE '+p+'-'+s+'-'+v for p,s in [('day','living'),('dusk','vestibule')] for v in ['baseline','candidate','restored']]
 terminals=[x['key'] for x in markers if x['key'].startswith(TERMINAL)]
 proof=(out/'proof.json').is_file()
 proof_status=''
 if proof:
  try:proof_status=json.loads((out/'proof.json').read_text()).get('status','')
  except (ValueError,OSError):pass
 terminal_seen=terminals==[TERMINAL+proof_status]
 valid_checkpoints=(proof_status=='baseline_only_no_defect_gate' and reported==baseline) or (proof_status=='night_ab_restored_visual_review_pending' and reported in (full,full+extra))
 accepted=(failure is None and status==0 and terminal_seen and proof and valid_checkpoints)
 d={'total_budget_s':total,'setup_no_progress_s':setup,'shot_no_progress_s':shot,'cleanup_no_progress_s':cleanup,'elapsed_s':round(time.monotonic()-started,3),'process_exit':status,'failure':failure,'progress':markers,'valid_checkpoint_sequence':valid_checkpoints,'proof_status':proof_status,'terminal_seen':terminal_seen,'proof_file_present':proof,'native_clean_exit_and_complete':accepted,'visual_acceptance':False}
 receipt.write_text(json.dumps(d,indent=2)+'\n')
 print('S37_WATCHDOG_RECEIPT',json.dumps(d),flush=True)
 if not accepted:
  with path.open(errors='replace') as f:
   tail=f.readlines()[-50:]
  print(''.join(tail),flush=True)
  return 1
 return 0
if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('--out',required=True);p.add_argument('--total',type=int,default=1200);p.add_argument('--setup',type=int,default=360);p.add_argument('--shot',type=int,default=240);p.add_argument('--cleanup',type=int,default=45);p.add_argument('command',nargs=argparse.REMAINDER)
 a=p.parse_args();cmd=a.command[1:] if a.command and a.command[0]=='--' else a.command
 raise SystemExit(run(a.out,cmd,a.total,a.setup,a.shot,a.cleanup))
