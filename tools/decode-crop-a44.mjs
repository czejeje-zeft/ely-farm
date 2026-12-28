import fs from 'node:fs/promises';
import {NodeIO} from '@gltf-transform/core';
import {ALL_EXTENSIONS} from '@gltf-transform/extensions';
import {dequantize,prune} from '@gltf-transform/functions';
import {MeshoptDecoder} from 'meshoptimizer';
import {createHash} from 'node:crypto';
const src='assets/source-crop-a44',dst='assets/source-crop-a44-native';
await fs.mkdir(dst,{recursive:true});await MeshoptDecoder.ready;
const manifest=JSON.parse(await fs.readFile(src+'/manifest.json','utf8'));
const io=new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({'meshopt.decoder':MeshoptDecoder});
const sha=b=>createHash('sha256').update(b).digest('hex');
const results=[];
for(const r of manifest.entries){
 const raw=await fs.readFile(src+'/'+r.file);if(sha(raw)!==r.sha256)throw Error('source mismatch '+r.file);
 const d=await io.read(src+'/'+r.file);const root=d.getRoot();
 const ext=root.listExtensionsUsed().find(x=>x.extensionName==='EXT_meshopt_compression');if(ext)ext.dispose();
 await d.transform(dequantize(),prune());
 let triangles=0;for(const m of root.listMeshes())for(const p of m.listPrimitives())triangles+=(p.getIndices()?.getCount()??p.getAttribute('POSITION').getCount())/3;
 if(triangles!==r.triangles)throw Error('triangle count changed '+r.file);
 await io.write(dst+'/'+r.file,d);const b=await fs.readFile(dst+'/'+r.file);
 results.push({...r,source_sha256:r.sha256,source_bytes:r.bytes,sha256:sha(b),bytes:b.length,derivative:'Meshopt decoded and dequantized; triangle count unchanged; original source retained'});
 console.log('A44_MESH_DECODE',r.file,triangles);
}
await fs.writeFile(dst+'/manifest.json',JSON.stringify({provider:'tevy.dev',license_page:'https://tevy.dev/docs',entries:results},null,2)+'\n');
