import fs from 'node:fs/promises';
import {NodeIO} from '@gltf-transform/core';
import {ALL_EXTENSIONS} from '@gltf-transform/extensions';
import {prune} from '@gltf-transform/functions';
import {createHash} from 'node:crypto';
const src='assets/source-premium-vehicles-a38',dst='assets/source-vehicle-lod-a51';
const m=JSON.parse(await fs.readFile(src+'/manifest.json','utf8'));
const io=new NodeIO().registerExtensions(ALL_EXTENSIONS);
const sum=x=>createHash('sha256').update(x).digest('hex');
const entries=[];await fs.mkdir(dst,{recursive:true});
for(const entry of m.entries){
 if(entry.file==='city-scooter.glb')continue;
 const input=await fs.readFile(src+'/'+entry.file);if(sum(input)!==entry.sha256)throw Error('source hash wrong '+entry.file);
 for(const lod of [1,2]){
  const doc=await io.read(src+'/'+entry.file),root=doc.getRoot();
  const scene=root.listScenes().find(s=>s.getName()==='LOD'+lod);if(!scene)throw Error('missing exact source scene');
  root.setDefaultScene(scene);
  for(const anim of root.listAnimations())anim.dispose();
  for(const s of root.listScenes())if(s!==scene)s.dispose();
  await doc.transform(prune());
  let triangles=0;for(const mesh of root.listMeshes())for(const prim of mesh.listPrimitives())triangles+=(prim.getIndices()?.getCount()??prim.getAttribute('POSITION').getCount())/3;
  if(triangles<=0||root.listScenes().length!==1)throw Error('invalid isolated scene');
  const file=entry.file.replace('.glb','-lod'+lod+'.glb');await io.write(dst+'/'+file,doc);const output=await fs.readFile(dst+'/'+file);
  entries.push({file,source_file:entry.file,source_sha256:entry.sha256,source_url:entry.source_url,license:entry.license,credit:entry.credit,source_scene:'LOD'+lod,lod,triangles,sha256:sum(output),bytes:output.length,derivative:'selected original authored LOD scene; unrelated scenes and animation removed, no reconstructed vehicle'});
  console.log('A51_SOURCE_LOD',file,triangles,output.length);
 }
}
await fs.writeFile(dst+'/manifest.json',JSON.stringify({source:m.creator,license:m.license,entries},null,2)+'\n');
