import fs from 'node:fs/promises';
import {NodeIO,PropertyType} from '@gltf-transform/core';
import {ALL_EXTENSIONS} from '@gltf-transform/extensions';
import {dedup,flatten,join,prune,compactPrimitive} from '@gltf-transform/functions';
import {MeshoptSimplifier as S} from 'meshoptimizer';
import {createHash} from 'node:crypto';
await S.ready;
const out='assets/source-house-a15/furniture',source=out+'/book_encyclopedia_set_01.glb';
const io=new NodeIO().registerExtensions(ALL_EXTENSIONS);
const d=await io.read(source);
await d.transform(dedup({propertyTypes:[PropertyType.MATERIAL]}),flatten(),join({keepNamed:false}));
let before=0,after=0,err=0;
for(const m of d.getRoot().listMeshes())for(const p of m.listPrimitives()){
 const ix=Uint32Array.from(p.getIndices().getArray()),v=Float32Array.from(p.getAttribute('POSITION').getArray());before+=ix.length/3;
 const [r,e]=S.simplify(ix,v,3,Math.max(90,Math.floor(ix.length/3*.23)*3),.009,[]);
 if(r.length<ix.length&&r.length>=90){p.setIndices(d.createAccessor().setType('SCALAR').setArray(Uint32Array.from(r)).setBuffer(p.getIndices().getBuffer()));compactPrimitive(p);}
 after+=p.getIndices().getCount()/3;err=Math.max(err,e);
}
await d.transform(prune());const file='book_encyclopedia_shelf_lod.glb';await io.write(out+'/'+file,d);const b=await fs.readFile(out+'/'+file);
const m=JSON.parse(await fs.readFile(out+'/manifest.json'));m.files=m.files.filter(x=>x.asset!=='book_encyclopedia_shelf_lod');
m.files.push({asset:'book_encyclopedia_shelf_lod',file,source:'book_encyclopedia_set_01.glb',source_triangles:before,triangles:after,normalized_error:err,meshes:d.getRoot().listMeshes().length,sha256:createHash('sha256').update(b).digest('hex'),bytes:b.length});
await fs.writeFile(out+'/manifest.json',JSON.stringify(m,null,2));console.log('SHELF_LOD',before,after,'meshes',d.getRoot().listMeshes().length,'error',err);
