"""Fetch the CC0 source assets used in the visualization from Poly Haven.
Originals are kept out of the deployed website; derived browser meshes are in dist/models.
"""
import concurrent.futures,json,subprocess
from pathlib import Path
assets=['island_tree_02','tree_small_02','grass_bermuda_01','fern_02','rock_moss_set_01','outdoor_table_chair_set_01','modern_arm_chair_01','sofa_02','modern_coffee_table_01','potted_plant_04','periwinkle_plant','island_tree_01','jacaranda_tree','flower_gazania','flower_ursinia','grass_medium_01','nettle_plant']
root=Path('/tmp/estate-assets')
def get(a):
 raw=subprocess.check_output(['curl','-fsSL','--max-time','30','https://api.polyhaven.com/files/'+a]);d=json.loads(raw)['gltf']['1k']['gltf']
 folder=root/a;folder.mkdir(parents=True,exist_ok=True)
 jobs=[(folder/(a+'_1k.gltf'),d['url'])]+[(folder/k,v['url']) for k,v in d['include'].items()]
 for path,url in jobs:
  path.parent.mkdir(parents=True,exist_ok=True)
  if not path.exists():subprocess.run(['curl','-fsSL','--max-time','180','--retry','2',url,'-o',str(path)],check=True)
 print(a,flush=True)
with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:list(pool.map(get,assets))
