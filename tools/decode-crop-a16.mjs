import {NodeIO} from '@gltf-transform/core';
import {ALL_EXTENSIONS} from '@gltf-transform/extensions';
import {dequantize,prune} from '@gltf-transform/functions';
import {MeshoptDecoder} from 'meshoptimizer';
import fs from 'node:fs/promises';
import path from 'node:path';
import {createHash} from 'node:crypto';
await MeshoptDecoder.ready;
const dir='assets/source-crop-a16';const m=JSON.parse(await fs.readFile(dir+'/manifest.json'));const io=new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({'meshopt.decoder':MeshoptDecoder});
for(const record of m.files.filter(p=>p.asset==='tomato-caged')){
 const src=path.join(process.env.USERPROFILE,'ely-farm-tools/crop-a16',record.file.replace('tomato-caged-lod','tevy-tomato-'));
 const d=await io.read(src);const root=d.getRoot();const ext=root.listExtensionsUsed().find(e=>e.extensionName==='EXT_meshopt_compression');if(ext)ext.dispose();await d.transform(dequantize(),prune());
 let triangles=0;for(const mesh of root.listMeshes())for(const p of mesh.listPrimitives())triangles+=(p.getIndices()?.getCount()??p.getAttribute('POSITION').getCount())/3;
 const dest=dir+'/'+record.file;await io.write(dest,d);record.source_sha256=createHash('sha256').update(await fs.readFile(src)).digest('hex');record.sha256=createHash('sha256').update(await fs.readFile(dest)).digest('hex');record.native_triangles=triangles;record.derivative='Meshopt decompression and dequantization for native Godot; source geometry and materials retained'; console.log('A16_TOMATO_NATIVE',record.file,triangles,root.listExtensionsUsed().map(e=>e.extensionName));
}
await fs.writeFile(dir+'/manifest.json',JSON.stringify(m,null,2)+'\n');
