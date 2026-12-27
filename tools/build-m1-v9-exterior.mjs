import fs from 'node:fs/promises';
import {NodeIO} from '@gltf-transform/core';
import {ALL_EXTENSIONS} from '@gltf-transform/extensions';
import {prune} from '@gltf-transform/functions';
const io=new NodeIO().registerExtensions(ALL_EXTENSIONS);
const src='dist/models/upgrade/house_L_207_furnished_assembly_v9_768px.glb';
const d=await io.read(src);
const allowed=new Set(['Arrival focal wall and stone relief','Ceilings removable','Deck and entry','Exterior walls and glazing','Main envelope','Roof','Rooftop lounge','Soft drapery','Interior partitions and doors','Wet area finishes']);
const keep=[];
for(const n of d.getRoot().listNodes()){
 const group=n.getName().split('/')[0].trim();
 if(allowed.has(group)){keep.push({name:n.getName(),group});}
 else n.dispose();
}
await d.transform(prune());
const out='assets/source-architecture/home-v9-exterior-lookdev.glb';
await io.write(out,d);
const triangles=d.getRoot().listMeshes().flatMap(m=>m.listPrimitives()).reduce((n,p)=>n+p.getIndices().getCount()/3,0);
await fs.writeFile('assets/source-architecture/home-v9-exterior-report.json',JSON.stringify({source:src,mode:'M1 comparison only, no furniture or interior design approval',canonicalAnchor:[126.04,35.17],sourceEnvelopeSize:[15,18],triangles,nodes:keep.length,groups:[...allowed]},null,2));
console.log('V9_EXTERIOR_CANDIDATE',keep.length,'nodes',triangles,'triangles',(await fs.stat(out)).size,'bytes');
