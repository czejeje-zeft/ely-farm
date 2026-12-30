import argparse,pathlib,hashlib,json,struct
P=pathlib.Path;R=P(__file__).parent;sha=lambda b:hashlib.sha256(b).hexdigest()
p=argparse.ArgumentParser();p.add_argument('--stage',type=P,required=True);p.add_argument('--source',type=P,required=True);p.add_argument('--proof',type=P,required=True);a=p.parse_args()
s=a.stage.resolve();source=a.source.resolve();dest=s/'assets/generated/tree-a26';assert s.name=='a136-native' and (s/'a136-runtime-manifest.json').is_file() and dest.is_dir()
pins=json.loads((R/'exact_R5_source_asset_receipt.json').read_text())
for n,h in {'island_tree_02-eco.glb':pins['source_glb_sha256'],**{n:r['sha256'] for n,r in pins['exact_source_images'].items()}}.items():assert sha((source/n).read_bytes())==sha((dest/n).read_bytes())==h,n
raw=(R/'A149-Ketapang-near.glb').read_bytes();assert sha(raw)=='c4ba20825ff57e2af36fc7cbbdef29bc12b333fd16e73dd5f34982efe726b09f'
count=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+count]);assert len(d['meshes'])==2 and len(d['materials'])==6 and len(d['images'])==7
tris=sum(d['accessors'][pr['indices']]['count']//3 for m in d['meshes'] for pr in m['primitives']);assert tris==93138
assert all(m.get('alphaMode','OPAQUE')=='OPAQUE' and not m.get('emissiveTexture') and not any(m.get('emissiveFactor',[0,0,0])) for m in d['materials'])
assert all('bufferView'in i and 'uri' not in i for i in d['images'])
base=20+count+8;imgs={}
for i,row in enumerate(d['images']):
 v=d['bufferViews'][row['bufferView']];b=raw[base+v.get('byteOffset',0):base+v.get('byteOffset',0)+v['byteLength']];imgs[str(i)]={'sha256':sha(b),'bytes':len(b),'mime':row['mimeType'],'name':row.get('name','')}
target=dest/'A149-Ketapang-near.glb';assert not target.exists();target.write_bytes(raw)
a.proof.write_text(json.dumps({'stage_only':True,'original_source_sha256':pins['source_glb_sha256'],'candidate_sha256':sha(raw),'triangles':tris,'embedded_images':imgs,'species':'Terminalia catappa botanically guided, photo surface surrogate not scan'},indent=2)+'\n')
print('A149_EXACT_SOURCE_NATIVE_QA_ASSET_STAGED_93138')
