import importlib.util
from pathlib import Path
spec=importlib.util.spec_from_file_location("stage",Path(__file__).with_name("prepare-playable-a106-lean.py"))
m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)
old='[application]\nrun/main_scene="res://menu.tscn"\n\n[autoload]\nGameState="*res://game_state.gd"\n'
current='menu_integrated_a115_life_s7d_review.tscn'
new=m.select_startup_scene(old,current)
assert new==old.replace('menu.tscn',current)
assert m.select_startup_scene(new,current)==new
historical=m.select_startup_scene(new,'menu_integrated_a113_r2_garden_candidate.tscn')
assert 'res://menu_integrated_a113_r2_garden_candidate.tscn' in historical
for bad in [old.replace('[application]','[not_application]'),old.replace('run/main_scene=', 'wrong='),old.replace('res://menu.tscn','uid://invalid'),old+'run/main_scene="res://evil.tscn"\n',old.replace('run/main_scene="res://menu.tscn"','run/main_scene="res://menu.tscn"\nrun/main_scene="res://other.tscn"')]:
    try:m.select_startup_scene(bad,current)
    except ValueError:pass
    else:raise AssertionError(bad)
for bad in ['../x.tscn','x.tscn"\nother=1','uid://bad']:
    try:m.select_startup_scene(old,bad)
    except ValueError:pass
    else:raise AssertionError(bad)
print('PASS startup selector: legacy, new, historical, invalid/duplicate rejection (11 cases)')
