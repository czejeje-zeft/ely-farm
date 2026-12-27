from pathlib import Path
import requests,hashlib,json
R=Path(__file__).resolve().parents[1];cache=Path.home()/'ely-farm-tools/animals-a21';cache.mkdir(exist_ok=True)
m=json.loads((R/'assets/source-animals-a21/source-manifest.json').read_text(encoding='utf-8'))
verified=[]
for r in m:
 if r['asset']=='innerscene-cow':continue # returned warning sign; respect provider notice and do not retry
 p=cache/(r['asset']+'.glb')
 if not p.exists():
  response=requests.get(r['url'],timeout=60);response.raise_for_status();assert response.content[:4]==b'glTF' and hashlib.sha256(response.content).hexdigest()==r['sha256'];p.write_bytes(response.content)
 assert hashlib.sha256(p.read_bytes()).hexdigest()==r['sha256']
 verified.append(r)
(cache/'manifest.json').write_text(json.dumps(verified,indent=2),encoding='utf-8')
