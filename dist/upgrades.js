import * as THREE from 'three';
import {GLTFLoader} from './vendor/loaders/GLTFLoader.js';
import {MeshoptDecoder} from './vendor/meshopt_decoder.module.js';
import {mergeGeometries} from './vendor/utils/BufferGeometryUtils.js';
const assetDir='models/upgrade/';
const loader=new GLTFLoader().setMeshoptDecoder(MeshoptDecoder);
const V=(x,y,z)=>new THREE.Vector3(x-200,y,z-125);
const Yaxis=new THREE.Vector3(0,1,0);
const zero=new THREE.Vector3(0,0,0);
const cache=new Map();
const load=n=>{if(!cache.has(n))cache.set(n,loader.loadAsync(assetDir+n+'.glb').then(g=>g.scene));return cache.get(n)};
const mark=o=>{o.traverse(m=>{if(m.isMesh){m.castShadow=true;m.receiveShadow=true;}});return o};
function normalize(scene,rotate=0,fit=null){
 const source=scene.clone(true),group=new THREE.Group();
 source.rotation.y+=rotate;group.add(source);group.updateMatrixWorld(true);
 const b=new THREE.Box3().setFromObject(group),s=b.getSize(new THREE.Vector3()),c=b.getCenter(new THREE.Vector3());
 if(!s.x||!s.y||!s.z)throw Error('Degenerate asset bounds');
 source.position.sub(new THREE.Vector3(c.x,b.min.y,c.z));
 // all target dimensions are nominal envelope, not a land-use change
 if(fit)group.scale.set(fit[0]/s.x,fit[1]/s.y,fit[2]/s.z);
 group.updateMatrixWorld(true);
 return group;
}
function cloneAt(root,x,z,y=0,rot=0){
 const g=root.clone(true);g.position.copy(V(x,y,z));g.rotation.y=rot;return mark(g);
}
function materialParts(group){
 group.updateMatrixWorld(true);const parts=new Map();
 group.traverse(o=>{
  if(!o.isMesh||Array.isArray(o.material))return;
  if(o.isInstancedMesh){let m=new THREE.Matrix4();for(let j=0;j<o.count;j++){o.getMatrixAt(j,m);add(o,o.matrixWorld.clone().multiply(m));}}
  else add(o,o.matrixWorld);
 });
 function add(o,m){
  let g=o.geometry.clone(); if(g.index){const n=g.toNonIndexed();g.dispose();g=n}
  for(const name of Object.keys(g.attributes))if(!['position','normal','uv'].includes(name))g.deleteAttribute(name);
  if(!g.attributes.normal)g.computeVertexNormals();
  if(!g.attributes.uv)g.setAttribute('uv',new THREE.BufferAttribute(new Float32Array(g.attributes.position.count*2),2));
  g.applyMatrix4(m);
  const id=o.material.uuid;
  if(!parts.has(id))parts.set(id,{material:o.material,geos:[]});
  parts.get(id).geos.push(g);
 }
 const result=[];
 for(const {material,geos} of parts.values()){
  const g=mergeGeometries(geos,false);if(!g)throw Error('Incompatible geometry');
  geos.forEach(x=>x.dispose());g.computeBoundingBox();g.computeBoundingSphere();result.push({g,material});
 }
 return result;
}
function batchAsset(root,sites){
 const g=new THREE.Group();const parts=materialParts(root);
 for(const {g:geometry,material} of parts){
  const mesh=new THREE.InstancedMesh(geometry,material,sites.length);mesh.castShadow=true;mesh.receiveShadow=true;
  const mat=new THREE.Matrix4();
  sites.forEach((s,i)=>{mat.compose(V(s.x,s.y??0,s.z),new THREE.Quaternion().setFromAxisAngle(Yaxis,s.rot??0),new THREE.Vector3(1,1,1));mesh.setMatrixAt(i,mat)});
  mesh.instanceMatrix.needsUpdate=true;mesh.computeBoundingSphere();g.add(mesh);
 }
 return g;
}
function instrument(name,g){g.name='upgrade:'+name;g.userData.upgradeAsset=name;return g;}
function proxy(root,group){return root.children.filter(x=>x.userData.upgradeGroup===group)}
function worldCrop(root,boxes){
 root.updateMatrixWorld(true);let dropped=0;
 root.traverse(o=>{
  if(!o.isMesh||o.isInstancedMesh)return;
  const old=o.geometry,p=old.attributes.position,idx=old.index;
  if(!p)return;
  const n=idx?idx.count:p.count, keep=new Uint32Array(n);let k=0,omit=0;
  const a=new THREE.Vector3(),b=new THREE.Vector3(),c=new THREE.Vector3();
  for(let i=0;i+2<n;i+=3){
   const ia=idx?idx.getX(i):i,ib=idx?idx.getX(i+1):i+1,ic=idx?idx.getX(i+2):i+2;
   a.fromBufferAttribute(p,ia).applyMatrix4(o.matrixWorld);b.fromBufferAttribute(p,ib).applyMatrix4(o.matrixWorld);c.fromBufferAttribute(p,ic).applyMatrix4(o.matrixWorld);
   const x=(a.x+b.x+c.x)/3+200,y=(a.y+b.y+c.y)/3,z=(a.z+b.z+c.z)/3+125;
   if(boxes.some(r=>x>=r[0]&&x<=r[1]&&y>=r[2]&&y<=r[3]&&z>=r[4]&&z<=r[5])){omit++;continue}
   keep[k++]=ia;keep[k++]=ib;keep[k++]=ic;
  }
  if(omit){const g=old.clone();g.setIndex(new THREE.BufferAttribute(keep.slice(0,k),1));g.clearGroups();o.geometry=g;dropped+=omit}
 });
 return dropped;
}
export function installUpgrades({scene,detailModels,renderer,plan,specialSites,upgradeSites,mobile}){
 if(!detailModels)return null;
 const state={groups:{},last:0};
 const jobs=[];
 const debug=new URLSearchParams(location.search).get('upgrade');
 const register=(name,point,radius,asset,make,old=[])=>{
  const entry={name,status:'idle',count:0,group:null};state.groups[name]=entry;
  jobs.push({name,point:V(point[0],0,point[1]),radius,asset,make,old,entry});
 };
 const groupProxies=n=>proxy(scene,n);
 function sitesFor(spec){return specialSites.filter(s=>s.species===spec)}
 // On-demand details. Original V5 objects stay in place on failed or deferred loads.
 const vehicles=[
 ['sedan','vehicle_sedan_hero_v2',131,62.25,2.06,1.49,4.286],
 ['family','vehicle_family_7seat_lod2_v2',134,62.25,2.06,1.65,4.286],
 ['offroad','vehicle_offroad_hero_v2',137,62.25,2.06,1.72,4.286],
 ['vario','vehicle_vario_style_custom_v3',140.275,59.725,.55,1.05,1.926],
 ['trail','vehicle_trail_hero_v2',141.175,59.725,.65,1.13,1.926],
 ['sport','vehicle_sportbike_hero_v2',142.075,59.725,.65,1.08,1.926],
 ['touring','vehicle_touring_hero_v2',142.975,59.725,.72,1.13,1.926]];
 for(const [name,asset,x,z,w,h,d] of vehicles)register(name,[136,60],70,asset,root=>{
  const b=new THREE.Box3().setFromObject(root),s=b.getSize(new THREE.Vector3());let r=s.x>s.z?Math.PI/2:0;
  return cloneAt(normalize(root,r,[w,h,d]),x,z);
 },groupProxies(name));
 register('garage',[136,54],70,'garage_private_13x9_v2_1024px',r=>cloneAt(normalize(r,0,[13.12,4.573,9.05]),136,54),groupProxies('garage'));
 register('tractor',[337,46.5],65,'vehicle_farm_tractor_custom_v2',r=>{
  const s=new THREE.Box3().setFromObject(r).getSize(new THREE.Vector3());
  return cloneAt(normalize(r,s.x>s.z?Math.PI/2:0,[2.528,2.75,4.305]),337,46.5,.04,1.1);
 },groupProxies('tractor'));
 const racks=[];for(const x of [352,360,368])for(let z=74;z<116;z+=7)racks.push({x:x+2,z:z+2.5});
 register('solar',[362,93],105,'farm_solar_rack_4x5_v2_lod1',r=>{
  const g=batchAsset(normalize(r,0,[4.045,3.266,5.051]),racks);
  const removed=worldCrop(detailModels.farm,racks.map(s=>[s.x-2.22,s.x+2.22,.01,3.6,s.z-2.72,s.z+2.72]));
  if(!removed)throw Error('Solar source geometry not found');g.userData.replacedTriangles=removed;return g;
 });
 const bales=[];for(let i=0;i<3;i++)for(let j=0;j<8;j++)for(let k=0;k<3;k++)bales.push({x:188.8+i*2.3,z:133.79+j*2.1,y:.30+k*.70});
 register('straw',[193,143],95,'straw_bale_rectangular_lod1',r=>{
  const s=new THREE.Box3().setFromObject(r).getSize(new THREE.Vector3());
  const g=batchAsset(normalize(r,s.x<s.z?Math.PI/2:0,[1.60,.69,1.18]),bales);
  const removed=worldCrop(detailModels.farm,bales.map(s=>[s.x-.83,s.x+.83,s.y-.005,s.y+.695,s.z-.63,s.z+.63]));
  if(!removed)throw Error('Straw source geometry not found');g.userData.replacedTriangles=removed;return g;
 });
 const foliage=[
 ['Pisang kepok','banana_kepok_photo_v3',[2.142,3.1,2.357]],
 ['Pisang raja','banana_raja_photo_v3',[2.142,3.1,2.357]],
 ['Bambu petung','bamboo_petung',[6.755,8.2,6.101]],
 ['Bambu apus','bamboo_apus',[6.755,8.2,6.101]],
 ['Sagu','sago_metroxylon_botanical_v2',[6.4,8,6.613]],
 ['Pepaya California','papaya_photo_v4',[4.091,3.15,4.315]],
 ['Buah naga','dragonfruit',[1.66,1.882,1.657]],
 ['Mangga kompak','mango_compact_dense_canopy_v5_lod1',null]];
 for(const [spec,asset,fit] of foliage){
  const sites=[...sitesFor(spec),...upgradeSites.filter(s=>s.species===spec)];
  if(!sites.length)continue;
  // Different species use their own coordinates. Dense meshes exist only near the camera.
  register(spec,[sites[0].x,sites[0].z],mobile?48:78,asset,root=>{
   const s=fit??[sites[0].crown*2,sites[0].h,sites[0].crown*2];
   return batchAsset(normalize(root,0,s),sites.map(p=>({...p,y:.04})));
  },groupProxies(spec));jobs.at(-1).sites=sites;
 }
 const greenhouseFrame=[];
 detailModels.greenhouse.traverse(o=>{if(o.isMesh&&/Concrete, warm gray|Brushed galvanised steel|Galvanised joining plates|Insect screen polyester|Greenhouse moulded UV polyethylene/i.test(o.material?.name??''))greenhouseFrame.push(o)});
 register('greenhouse',[90,87.5],85,'greenhouse_tropical_detail_v2',r=>{
  // Replace only the structural frame; preserve the original crop meshes, bed rows and irrigation.
  if(!greenhouseFrame.length)throw Error('Original greenhouse frame not found');
  const n=normalize(r,0,[10.247,4.174,25.231]),remove=[];
  n.traverse(o=>{if(o.isMesh&&/growing medium|planting medium|irrigation tubing/i.test(o.material?.name??''))remove.push(o)});
  remove.forEach(o=>o.removeFromParent());
  return batchAsset(n,[75,85,95,105].map(x=>({x,z:87.5})));
 },greenhouseFrame);
 register('lawn',[120,28],50,'lawn_bermuda_trimmed_v6_lod2',r=>{
  // Tiled real grass geometry only on pre-existing lawn rectangles; path and buildings unchanged.
  const tiles=[];
  for(const [x,z,w,d] of [[112,20,30,5.8],[112,26,9.8,8.8],[112,47.1,5.8,12.9],[122.5,47.1,6.2,12.9],[138,20,4,29]]){
   for(let a=x+.36;a<x+w-.36;a+=.72)for(let b=z+.36;b<z+d-.36;b+=.72)tiles.push({x:a,z:b,y:.077,rot:((Math.round(a*10)+Math.round(b*10))%4)*Math.PI/2});
  }
  tiles.sort((a,b)=>Math.hypot(a.x-120,a.z-35)-Math.hypot(b.x-120,b.z-35));
  const g=batchAsset(normalize(r,0,[.72,.15,.72]),tiles.slice(0,mobile?35:85));g.userData.tileCount=mobile?35:85;return g;
 });
 if(window.estateHouseUpgradeAvailable!==false)register('house',[129,35],80,'house_L_207_furnished_assembly_v9_768px',r=>{
  // V9 coordinates are derived from the exact 207m² L geometry:
  // world x=126.04+model.x, world z=35.17+model.z (Blender y north).
  const house=r.clone(true);house.position.copy(V(126.04,0,35.17));mark(house);return house;
 },[detailModels.home]);
 state.update=(now,eye,target)=>{
  if(now-state.last<400)return;state.last=now;
  for(const j of jobs){
   const near=debug==='all'||debug===j.name||(j.sites?j.sites.some(p=>Math.min(eye.distanceTo(V(p.x,0,p.z)),target.distanceTo(V(p.x,0,p.z)))<j.radius):Math.min(eye.distanceTo(j.point),target.distanceTo(j.point))<j.radius);
   const e=j.entry;
   if(e.status==='loaded'){
    // Farm replacements have physically removed old triangles. Keep them visible at overview.
    const active=near||j.name==='solar'||j.name==='straw';
    if(e.group.visible!==active){e.group.visible=active;j.old.forEach(o=>o.visible=!active);renderer.shadowMap.needsUpdate=true}
   }else if(near&&e.status==='idle'&&(!debug||debug===j.name||debug==='all')){
    // Bound concurrent downloads and decoding (especially mobile).
    if(Object.values(state.groups).filter(g=>g.status==='loading').length>=(mobile?1:2))continue;
    e.status='loading';
    load(j.asset).then(r=>{
     const g=instrument(j.name,j.make(r));scene.add(g);e.group=g;e.status='loaded';
     e.count=j.sites?.length??(j.name==='solar'?racks.length:j.name==='straw'?bales.length:j.name==='greenhouse'?4:j.name==='lawn'?(g.userData.tileCount??1):1);
     e.source=j.asset;e.replacedTriangles=g.userData.replacedTriangles??0;
     j.old.forEach(o=>o.visible=false);renderer.shadowMap.needsUpdate=true;
    }).catch(err=>{e.status='failed';e.error=String(err);console.warn('Asset upgrade fallback:',j.name,err)});
   }
  }
 };
 return state;
}
