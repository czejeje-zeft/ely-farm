"""Fail-fast bounded native route, no foreign process."""
import os,sys,time,signal,subprocess,selectors,json,pathlib
out=pathlib.Path(os.environ["ELY_W147_OUT"])
start=last=time.monotonic();stopped=None
with (out/"native.log").open("wb") as log:
 p=subprocess.Popen(sys.argv[1:],stdout=subprocess.PIPE,stderr=subprocess.STDOUT,start_new_session=True,bufsize=0)
 sel=selectors.DefaultSelector();sel.register(p.stdout,selectors.EVENT_READ);pending=b""
 while True:
  for key,_ in sel.select(1):
   data=os.read(key.fd,65536)
   if not data:sel.unregister(key.fileobj);continue
   log.write(data);log.flush();sys.stdout.buffer.write(data);sys.stdout.buffer.flush();pending+=data
   while b"\n" in pending:
    line,pending=pending.split(b"\n",1)
    if any(x in line for x in (b"W147_NATIVE_REJECTED",b"SCRIPT ERROR",b"Parse Error",b"Shader compilation failed",b"SHADER ERROR")):
     stopped="native fail marker";break
    if b"W147_NATIVE_CHECKPOINT" in line or b"A124_FARM_LIFE_SOURCE_READY" in line:last=time.monotonic()
  now=time.monotonic()
  if stopped or now-start>1000 or now-last>180:
   stopped=stopped or ("total deadline" if now-start>1000 else "checkpoint idle 180s")
   try:os.killpg(p.pid,signal.SIGTERM)
   except ProcessLookupError:pass
   try:p.wait(10)
   except subprocess.TimeoutExpired:
    try:os.killpg(p.pid,signal.SIGKILL)
    except ProcessLookupError:pass
    p.wait()
   break
  if p.poll() is not None and not sel.get_map():break
r={"exit_code":p.returncode,"elapsed_s":round(time.monotonic()-start,3),"watchdog":stopped,"marker":b"W147_ACTUAL_DRY_WET_THREE_STONES_AB_CAPTURED_REVIEW_REQUIRED" in (out/"native.log").read_bytes(),"proof_exists":(out/"proof.json").exists()}
(out/"watchdog.json").write_text(json.dumps(r,indent=2)+"\n");print(r)
raise SystemExit((1 if stopped=="native fail marker" else 124) if stopped else (p.returncode or (0 if r["marker"] and r["proof_exists"] else 1)))
