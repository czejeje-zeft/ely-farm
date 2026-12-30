"""Run bounded actual native QA, preserve last checkpoint even on driver stall.
Use only on isolated CI stage, no other engine process managed."""
import os,sys,time,signal,subprocess,selectors,json,pathlib
if len(sys.argv)<2: raise SystemExit("usage: watch_native.py command ...")
out=pathlib.Path(os.environ["ELY_A139_WORLD_OUT"]);out.mkdir(parents=True,exist_ok=True)
start=last=time.monotonic();seen=False;stopped=None
mode=os.environ["ELY_A139_WORLD_MODE"];scenario=os.environ["ELY_A139_WORLD_SCENARIO"]
assert mode in ("source","r2") and scenario in ("daylight","night")
expected_marker=(f"A139_ACTUAL_WORLD_SOURCE_RECEIPT_PASS {scenario}" if mode=="source" else f"A139_ACTUAL_WORLD_COURTYARD_CAPTURED_REVIEW_REQUIRED {scenario} {mode}").encode()
with (out/"native.log").open("wb") as log:
 p=subprocess.Popen(sys.argv[1:],stdout=subprocess.PIPE,stderr=subprocess.STDOUT,start_new_session=True,bufsize=0)
 sel=selectors.DefaultSelector();sel.register(p.stdout,selectors.EVENT_READ)
 pending=b""
 while True:
  for key,_ in sel.select(1):
   data=os.read(key.fd,65536)
   if not data:sel.unregister(key.fileobj);continue
   log.write(data);log.flush();sys.stdout.buffer.write(data);sys.stdout.buffer.flush()
   pending+=data
   while b"\n" in pending:
    line,pending=pending.split(b"\n",1)
    if b"A139_WORLD_QA_REJECTED" in line or b"SCRIPT ERROR" in line or b"Parse Error" in line:
     stopped="native fail marker";break
    if b"A139_WORLD_CHECKPOINT" in line or b"A124_FARM_LIFE_SOURCE_READY" in line:
     last=time.monotonic();seen=True
  now=time.monotonic()
  if p.poll() is not None and not sel.get_map():break
  if stopped or now-start>540 or now-last>150:
   stopped=stopped or ("total deadline" if now-start>540 else "no checkpoint for 150 seconds")
   try:os.killpg(p.pid,signal.SIGTERM)
   except ProcessLookupError:pass
   try:p.wait(10)
   except subprocess.TimeoutExpired:
    try:os.killpg(p.pid,signal.SIGKILL)
    except ProcessLookupError:pass
    p.wait()
   break
receipt={"exit_code":p.returncode,"elapsed_s":round(time.monotonic()-start,3),"watchdog":stopped,"actual_marker":expected_marker in (out/"native.log").read_bytes(),"proof_exists":(out/"proof.json").exists()}
(out/"watchdog.json").write_text(json.dumps(receipt,indent=2)+"\n")
print(receipt)
raise SystemExit((1 if stopped=="native fail marker" else 124) if stopped else (p.returncode or (0 if receipt["actual_marker"] and receipt["proof_exists"] else 1)))
