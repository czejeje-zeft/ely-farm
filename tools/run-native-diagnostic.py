"""Linux optional QA watchdog: fail fast on strict log error, no scene acceptance."""
import argparse,os,re,selectors,signal,subprocess,sys,time
from pathlib import Path
BAD=re.compile(rb'SCRIPT ERROR|Parse Error|ERROR:|Leaked instance|ObjectDB')
def run(args,limit,log):
 assert args and 1<=limit<=900
 with log.open('wb') as f:
  p=subprocess.Popen(args,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,start_new_session=True)
  s=selectors.DefaultSelector();s.register(p.stdout,selectors.EVENT_READ)
  deadline=time.monotonic()+limit;buf=b'';rc=None
  try:
   while time.monotonic()<deadline:
    for key,_ in s.select(timeout=min(.5,max(0,deadline-time.monotonic()))):
     chunk=os.read(key.fd,65536)
     if not chunk:s.unregister(key.fileobj);continue
     f.write(chunk);f.flush();sys.stdout.buffer.write(chunk);sys.stdout.buffer.flush()
     buf+=chunk
     if BAD.search(buf):
      rc=1;break
     if b'\n' in buf:buf=buf.rsplit(b'\n',1)[-1]
     if len(buf)>1024*1024:buf=buf[-4096:]
    if rc is not None:break
    if p.poll() is not None and not s.get_map():rc=p.returncode;break
   if rc is None:rc=124
   if rc!=0 and p.poll() is None:
    os.killpg(p.pid,signal.SIGTERM)
    try:p.wait(timeout=3)
    except subprocess.TimeoutExpired:os.killpg(p.pid,signal.SIGKILL);p.wait()
   if rc!=0:print('A136_DIAGNOSTIC_WATCHDOG_REJECTED',rc)
   return rc
  finally:
   s.close()
   if p.poll() is None:
    os.killpg(p.pid,signal.SIGKILL);p.wait()
if __name__=='__main__':
 a=argparse.ArgumentParser();a.add_argument('--timeout',required=True,type=int);a.add_argument('--log',required=True,type=Path);a.add_argument('cmd',nargs=argparse.REMAINDER);v=a.parse_args();raise SystemExit(run(v.cmd[1:] if v.cmd and v.cmd[0]=='--' else v.cmd,v.timeout,v.log))
