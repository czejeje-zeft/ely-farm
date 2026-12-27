import fs from 'node:fs/promises';
import { NodeIO } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { prune, compactPrimitive } from '@gltf-transform/functions';
import { MeshoptSimplifier as S } from 'meshoptimizer';
import { createHash } from 'node:crypto';
await S.ready;
const root='assets/foliage-cache/plant-a12',out='assets/source-plant-a12';
const io=new NodeIO().registerExtensions(ALL_EXTENSIONS);
const selected={
 grass_bermuda_01:[3,5,8,9,12,17],grass_medium_02:[1,3,4],
 anthurium_botany_01:[0,1],calathea_orbifolia_01:[0,2],shrub_04:[0]
};
const result=[];
for (const [asset,indices] of Object.entries(selected)){
 for(const i of indices){
  const d=await io.read(root+'/'+asset+'/masked.gltf');
  const keep=d.getRoot().listNodes()[i],name=keep.getName();
  keep.setTranslation([0,0,0]);
  for(const n of d.getRoot().listNodes())if(n!==keep)n.dispose();
  await d.transform(prune());
  let tris=0,bb=[];
  for(const p of keep.getMesh().listPrimitives()){
   tris+=p.getIndices().getCount()/3;
   const pos=p.getAttribute('POSITION');
   bb.push({min:pos.getMin([]),max:pos.getMax([])});
   p.getMaterial()?.setDoubleSided(true);
  }
  const file=name+'-original.glb';await io.write(out+'/'+file,d);
  let bytes=await fs.readFile(out+'/'+file);
  result.push({asset,node:name,file,lod:'original',triangles:tris,bytes:bytes.length,sha256:createHash('sha256').update(bytes).digest('hex'),bounds:bb});
  console.log('ORIGINAL',name,tris,bytes.length);
  // Tiny Bermuda specimens use source topology intact. For the larger
  // plants, preserve the original material/UVs and simplify the surface.
  if(tris<900)continue;
  for(const p of keep.getMesh().listPrimitives()){
   const ix=Uint32Array.from(p.getIndices().getArray()),pts=Float32Array.from(p.getAttribute('POSITION').getArray());
   const uv=p.getAttribute('TEXCOORD_0')?.getArray();
   const normal=p.getAttribute('NORMAL')?.getArray();
   const target= Math.max(80,Math.floor(ix.length/3*.40));
   const [reduced,error]=S.simplify(ix,pts,3,target*3,.012,[]);
   if(reduced.length<ix.length && reduced.length>=90){
    p.setIndices(d.createAccessor().setType('SCALAR').setArray(Uint32Array.from(reduced)).setBuffer(p.getIndices().getBuffer()));
    compactPrimitive(p);
   }
   console.log('LOD',name,ix.length/3,p.getIndices().getCount()/3,'normalized',error);
  }
  await d.transform(prune());
  const after=keep.getMesh().listPrimitives().reduce((a,p)=>a+p.getIndices().getCount()/3,0);
  const lodFile=name+'-mid.glb';await io.write(out+'/'+lodFile,d);bytes=await fs.readFile(out+'/'+lodFile);
  result.push({asset,node:name,file:lodFile,lod:'mid',triangles:after,bytes:bytes.length,sha256:createHash('sha256').update(bytes).digest('hex')});
 }
}
await fs.writeFile(out+'/manifest.json',JSON.stringify({source:'source-manifest.json',license:'CC0',files:result},null,2));
