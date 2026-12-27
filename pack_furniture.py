# Use shared glTF helpers without rerunning tree preprocessing.
exec(open('prepare_assets.py').read().split("d,acc,p=load('island_tree_02')")[0])
for asset,name in [('outdoor_table_chair_set_01','outdoor'),('modern_arm_chair_01','armchair'),('sofa_02','sofa'),('modern_coffee_table_01','coffee'),('potted_plant_04','potted')]:
 d,acc,p=load(asset);parts=[]
 for nd in d['nodes']:
  if 'mesh' not in nd:continue
  # glTF node rotations are around Y for these assets
  q=nd.get('rotation',[0,0,0,1]);ang=2*np.arctan2(q[1],q[3]);R=np.array([[np.cos(ang),0,np.sin(ang)],[0,1,0],[-np.sin(ang),0,np.cos(ang)]])
  for pr in d['meshes'][nd['mesh']]['primitives']:
   v,n,u,idx,tex=mesh(asset,pr,d,p,acc);v=v@R.T+np.array(nd.get('translation',[0,0,0]));n=n@R.T;parts.append((v,n,u,idx.ravel(),tex))
 save(name,parts)
