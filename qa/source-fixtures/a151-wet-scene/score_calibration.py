import json,pathlib,sys
import numpy as np
p=pathlib.Path(sys.argv[1]);r=json.loads((p/"marker-calibration.json").read_text())
assert r["actual_native_small_fixture_not_game"] and r["exact_a122_source_shader_restored"]
assert (p/"marker-calibration.png").stat().st_size>100
cols={x["category"]:np.array(x["rgb"]) for x in r["samples"]}
assert set(cols)=={"lawn","terrain","paver","near_leaf","near_wood","far_tree","calathea"}
for k,c in cols.items():
 assert c.max()-c.min()>80,(k,c)
 for kk,cc in cols.items():
  if k!=kk:assert np.max(np.abs(c-cc))>35,(k,kk,c,cc)
chart=r["neutral_chart"];assert len(chart)==6
for row in (0,1):
 seq=[float(np.mean(x["rgb"])) for x in chart if x["row"]==row]
 assert len(seq)==3 and seq[0]+8<seq[1] and seq[1]+8<seq[2],(row,seq)
print("A151_WET_SCENE_TINY_GRAPHICAL_CALIBRATION_PASS")
