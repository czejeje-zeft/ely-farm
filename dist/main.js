import * as THREE from 'three';
import { OrbitControls } from './vendor/OrbitControls.js';
import plan from './data.js';
import {SoftRenderer} from './soft.js';
import {HDRLoader} from './vendor/HDRLoader.js';
import {GLTFLoader} from './vendor/loaders/GLTFLoader.js';
import { MeshoptDecoder } from './vendor/meshopt_decoder.module.js';
import plantRows from './crops-v4.js';
import {installUpgrades} from './upgrades.js';
import {makeTerrain,createLawnDetail,bakeTopCanopy} from './terrain-detail.js';
const $=id=>document.getElementById(id), vp=$('viewport');
const baseLoads=[];
function trackedLoad(loader,url,onLoad){
 let finish;const done=new Promise(r=>finish=r);baseLoads.push(done);
 return loader.load(url,t=>{try{onLoad?.(t)}finally{fastDirty=true;finish(true)}},undefined,e=>{console.warn('Texture loading fallback',url);finish(false)});
}
const mobile=innerWidth<700;
const query=typeof location!=='undefined'?new URLSearchParams(location.search):new URLSearchParams();
const fast=typeof location!=='undefined'&&!query.has('manual')&&query.get('quality')!=='high';
let fastDirty=true;
const X=x=>x-200,Z=y=>y-125;
const scene=new THREE.Scene(); scene.background=new THREE.Color(0xcbe0e7);scene.fog=new THREE.FogExp2(0xcadce0,.0008);
const fovFor=()=>Math.min(100,2*Math.atan(Math.tan(44*Math.PI/360)/Math.min(1,innerWidth/innerHeight))*180/Math.PI);
const camera=new THREE.PerspectiveCamera(fovFor(),innerWidth/innerHeight,.5,2200);
let renderer,software=false;
try{renderer=new THREE.WebGLRenderer({antialias:!fast,powerPreference:'high-performance'});}catch(err){renderer=new SoftRenderer();software=true;$('shadowToggle').classList.add('hide');}
// Detailed architectural GLB assets share the exact same site coordinate system.
// The compatibility painter is explicitly schematic. Never silently mislabel it.
let detailModels=null;
if(!software){
 try{
  const L=new GLTFLoader().setMeshoptDecoder(MeshoptDecoder);
  const names=['home','greenhouse','farm','cow','sheep','duck','hen','goose','turkey','tractor','banana','bamboo','palm','corn'];
  const loaded=await Promise.all(names.map(n=>L.loadAsync((fast?'models/preview-candidate/':'models/v5/')+n+'.glb?v=8')));
  if(fast){for(const item of loaded)item.scene.traverse(o=>{if(!o.isMesh)return;for(const m of (Array.isArray(o.material)?o.material:[o.material]))if(m?.isMeshPhysicalMaterial){m.transmission=0;m.clearcoat=0;m.sheen=0;m.ior=1.45;m.needsUpdate=true;}});}
  detailModels=Object.fromEntries(names.map((n,i)=>[n,loaded[i].scene]));
 }catch(error){console.warn('V5 detailed models could not be loaded:',error);}
}
const useV5=!!detailModels;
renderer.setPixelRatio(fast?Math.min(devicePixelRatio,.75):Math.min(devicePixelRatio,mobile?1.25:1.7)); renderer.setSize(innerWidth,innerHeight);renderer.outputColorSpace=THREE.SRGBColorSpace;renderer.toneMapping=THREE.ACESFilmicToneMapping;renderer.toneMappingExposure=1.05; renderer.shadowMap.enabled=!software&&!fast; renderer.shadowMap.type=THREE.PCFSoftShadowMap;renderer.shadowMap.autoUpdate=false;renderer.shadowMap.needsUpdate=true;vp.appendChild(renderer.domElement);
const ambient=new THREE.HemisphereLight(0xe7f2ff,0x767047,.72);scene.add(ambient);
const sun=new THREE.DirectionalLight(0xffefd5,3.6);sun.position.set(-220,272,-195);sun.castShadow=true;sun.shadow.camera.left=-380;sun.shadow.camera.right=380;sun.shadow.camera.top=300;sun.shadow.camera.bottom=-300;sun.shadow.camera.near=5;sun.shadow.camera.far=950;sun.shadow.mapSize.set(fast?768:mobile?1536:3072,fast?768:mobile?1536:3072);sun.shadow.radius=4;sun.shadow.bias=-.0005;sun.shadow.normalBias=.05;scene.add(sun,sun.target);
if(!software&&!fast){trackedLoad(new HDRLoader(),'textures/sky.hdr',t=>{t.mapping=THREE.EquirectangularReflectionMapping;scene.environment=t;scene.environmentIntensity=.95;scene.background=t;scene.backgroundBlurriness=.09;scene.backgroundIntensity=.65;renderer.shadowMap.needsUpdate=true;});}
if(!software&&!fast){for(const [x,z,y,power] of [[124.8,30.7,3.4,27],[133.2,39.1,3.4,35],[127.4,32.6,3.4,22]]){const l=new THREE.PointLight(0xffd6a0,power,8,2);l.position.set(X(x),y,Z(z));scene.add(l);}}
const controls=new OrbitControls(camera,renderer.domElement);controls.enableDamping=true;controls.dampingFactor=.09;controls.minDistance=3.8;controls.maxDistance=1050;controls.maxPolarAngle=Math.PI/2-.015;controls.target.set(12,0,0);controls.zoomSpeed=.85;controls.rotateSpeed=.65;
const mats=new Map(), buckets=new Map(), tmp=new THREE.Object3D();
let batchGroup='';
const boxGeo=new THREE.BoxGeometry(1,1,1), sphereGeo=new THREE.SphereGeometry(1,14,10), icoGeo=new THREE.IcosahedronGeometry(1,2), cylGeo=new THREE.CylinderGeometry(.76,1,1,12), coneGeo=new THREE.ConeGeometry(1,1,12);
const loader=new THREE.TextureLoader(), texcache=new Map();
function texture(name,repeat=1,kind='diff'){let key=name+':'+repeat+':'+kind;if(texcache.has(key))return texcache.get(key);let ext=name==='foliage'||name==='water-normal'||name.startsWith('tree-photo')?'png':'jpg';let url=name.startsWith('tree-photo')?'models/'+name+'.png':name==='foliage'||name==='water-normal'?'textures/'+name+'.'+ext:'textures/'+name+'_'+kind+'.'+ext;const t=trackedLoad(loader,url+'?v=5',()=>{if(software)renderer.last='';else renderer.shadowMap.needsUpdate=true;});t.wrapS=t.wrapT=THREE.RepeatWrapping;t.repeat.set(repeat,repeat);t.anisotropy=Math.min(renderer.capabilities.getMaxAnisotropy(),8);if(kind==='diff')t.colorSpace=THREE.SRGBColorSpace;texcache.set(key,t);return t}
const textureGroups={
 metal:[0x423c37,0x4d4941,0x554f46,0x746352,0x82664b,0x656d65,0x73635a,0x77847d,0x8a8a7b,0x577f71,0x6b8a77,0x6e8c7b,0x746d5e,0x747565,0x7d8b81,0x857057,0x82765c,0x8d7c61,0x896849,0x876d50,0x777c64,0x758372,0x877b65,0x877a67],
 wood:[0x815b46,0x9e7857,0x70533e,0xa58867,0x725642,0x927159,0xbba481,0xb49b75,0xa99b7c,0xb28d64,0xb7a287,0xc7ad89,0xc4b292,0x958674],
 stone:[0xa99d83,0xcabca2,0x797c6b,0x978979,0xc2b4a0,0xc5b29a,0xbcad91,0xc8b18d,0xd6c3a2],
 asphalt:[0x99938b],gravel:[0xc2ad8a,0xb8a58a,0xc8aa75,0x999a89]
};
const textureFor=new Map();Object.entries(textureGroups).forEach(([key,colors])=>colors.forEach(c=>textureFor.set(c,key)));
function mat(color,opts={}){const key=color+JSON.stringify(opts);if(!mats.has(key)){
  const o={...opts};let kind=o.kind||textureFor.get(color);delete o.kind;if(kind==='wood')kind='oak';if(kind==='stone')kind='stackstone';
  let cfg={color,roughness:.86,...o};delete cfg.greenhouseFilm;let m;
  if(kind==='treePhoto'||kind==='treePhoto2'){cfg={color:0xffffff,map:texture(kind==='treePhoto'?'tree-photo':'tree-photo2'),alphaTest:.30,side:THREE.DoubleSide,roughness:.96};m=new THREE.MeshStandardMaterial(cfg);m.userData.foliage=true;m.userData.treeProxy=true;m.userData.variant=kind==='treePhoto'?0:1;}
  else if(kind==='cropLeaf'){m=new THREE.MeshStandardMaterial({map:texture('crop_leaf'),color,roughness:.79,side:THREE.DoubleSide,shadowSide:THREE.FrontSide});m.userData.cropLeaf=true;}
  else if(kind==='foliage'){cfg={color:0xffffff,map:texture('foliage'),alphaTest:.38,side:THREE.DoubleSide,roughness:.93,...o};m=new THREE.MeshStandardMaterial(cfg);m.userData.foliage=true}
  else if(kind==='water'){cfg={color:0xc4d2c0,map:texture('water',5),normalMap:texture('water-normal',8,'normal'),normalScale:new THREE.Vector2(.65,.65),roughness:.22,metalness:.10,...o};m=new THREE.MeshStandardMaterial(cfg);m.userData.water=true}
  else if(kind==='grass'){cfg={color:0xc5d0ad,map:texture('grass',160),normalMap:texture('grass',160,'nor_gl'),roughness:.95,...o};m=new THREE.MeshStandardMaterial(cfg);m.userData.groundGrass=true}
  else if(kind){let tint=new THREE.Color(color).lerp(new THREE.Color(0xffffff),.62);let r=kind==='metal'?5:kind==='oak'?3:kind==='asphalt'?15:3;
    cfg={color:tint,map:texture(kind,r),normalMap:texture(kind,r,'nor_gl'),roughnessMap:texture(kind,r,'rough'),normalScale:new THREE.Vector2(.55,.55),roughness:.85,metalness:kind==='metal'?.38:0,...o};m=new THREE.MeshStandardMaterial(cfg);m.userData.photoMaterial=kind;}
  else {if(o.greenhouseFilm){m=new THREE.MeshPhysicalMaterial({color:0xdde9dd,roughness:.27,metalness:0,transmission:.25,transparent:true,opacity:.19,depthWrite:false,side:THREE.DoubleSide});m.userData.greenhouseFilm=true;mats.set(key,m);return m;}if(color===0x73969a){m=new THREE.MeshPhysicalMaterial({color:0xacc8ce,roughness:.09,metalness:.0,transmission:.55,thickness:.045,ior:1.48,transparent:true,opacity:.82});m.userData.glazing=true;mats.set(key,m);return m;}if([0x405a61,0x547276,0x4b6666,0x354d55,0x264b70].includes(color))cfg={...cfg,roughness:.19,metalness:.45};m=new THREE.MeshStandardMaterial(cfg)}
  mats.set(key,m)
}return mats.get(key)}
// Crossed leaf-sprays with real alpha silhouettes; narrow woody branches keep canopies open.
const leafGeo=new THREE.BufferGeometry();{let pos=[],uv=[],norm=[];for(let k=0;k<3;k++){let a=k*Math.PI/3,c=Math.cos(a),s=Math.sin(a);let v=[[-.5*c,-.5,-.5*s],[.5*c,-.5,.5*s],[.5*c,.5,.5*s],[-.5*c,.5,-.5*s]];for(let i of [0,1,2,0,2,3]){pos.push(...v[i]);uv.push(...[[0,0],[1,0],[1,1],[0,1]][i]);norm.push(s,0,-c)}}leafGeo.setAttribute('position',new THREE.Float32BufferAttribute(pos,3));leafGeo.setAttribute('uv',new THREE.Float32BufferAttribute(uv,2));leafGeo.setAttribute('normal',new THREE.Float32BufferAttribute(norm,3))}
const bladeGeo=new THREE.BufferGeometry();{const verts=[],norms=[];for(let i=0;i<5;i++){const a=i*Math.PI/2.5,dx=Math.cos(a),dz=Math.sin(a);const baseX=dx*.04,baseZ=dz*.04,tipX=dx*.65,tipZ=dz*.65;const w=.035;for(const v of [[baseX-dz*w,0,baseZ+dx*w],[baseX+dz*w,0,baseZ-dx*w],[tipX,.85,tipZ],[baseX+dz*w,0,baseZ-dx*w],[dx*.32,.48-w,dz*.32],[tipX,.85,tipZ]]){verts.push(...v);norms.push(0,0,1)}}bladeGeo.setAttribute('position',new THREE.Float32BufferAttribute(verts,3));bladeGeo.setAttribute('normal',new THREE.Float32BufferAttribute(norms,3));bladeGeo.computeVertexNormals()}
function batch(geo,color,x,y,z,sx,sy,sz,rotation=[0,0,0],opts={}){
 const key=batchGroup+':'+geo.uuid+':'+color+':'+JSON.stringify(opts);if(!buckets.has(key))buckets.set(key,{geo,material:mat(color,opts),items:[],group:batchGroup});
 tmp.position.set(X(x),y,Z(z));tmp.rotation.set(...rotation);tmp.scale.set(sx,sy,sz);tmp.updateMatrix();buckets.get(key).items.push(tmp.matrix.clone());
}
const B=(x,z,w,d,h,color,y=0,rot=0,opts={})=>batch(boxGeo,color,x+w/2,y+h/2,z+d/2,w,h,d,[0,rot,0],opts);
const O=(x,y,z,sx,sy,sz,color,geo=sphereGeo,r=[0,0,0])=>batch(geo,color,x,y,z,sx,sy,sz,r);
const post=(x,z,h=.95,r=.10,color=0x624b3b,base=0)=>batch(cylGeo,color,x,base+h/2,z,r,h,r);
function beam(x,y,z,x2,y2,z2,thick,color){const a=new THREE.Vector3(X(x),y,Z(z)),b=new THREE.Vector3(X(x2),y2,Z(z2));const v=b.clone().sub(a);tmp.position.copy(a.clone().add(b).multiplyScalar(.5));tmp.quaternion.setFromUnitVectors(new THREE.Vector3(0,1,0),v.clone().normalize());tmp.scale.set(thick,v.length(),thick);tmp.updateMatrix();const k=batchGroup+':'+boxGeo.uuid+':'+color+':{}';if(!buckets.has(k))buckets.set(k,{geo:boxGeo,material:mat(color),items:[],group:batchGroup});buckets.get(k).items.push(tmp.matrix.clone());}
function flush(){for(const {geo,material,items,group} of buckets.values()){const mesh=new THREE.InstancedMesh(geo,material,items.length);items.forEach((m,i)=>mesh.setMatrixAt(i,m));mesh.castShadow=!(mobile&&material.userData.cropLeaf);mesh.receiveShadow=true;mesh.userData.upgradeGroup=group;scene.add(mesh)}}
function plane(x,z,w,d,material,y=.0){if(material.userData.water){let q=material.clone();q.userData.water=true;q.map=material.map.clone();q.map.repeat.set(w/6,d/6);q.map.needsUpdate=true;q.normalMap=material.normalMap.clone();q.normalMap.repeat.set(w/3,d/3);q.normalMap.needsUpdate=true;material=q;}const m=new THREE.Mesh(new THREE.PlaneGeometry(w,d),material);m.rotation.x=-Math.PI/2;m.position.set(X(x+w/2),y,Z(z+d/2));m.receiveShadow=true;scene.add(m);return m}
const tex=trackedLoad(new THREE.TextureLoader(),'ground-real.jpg?v=5',()=>{if(software)renderer.last='';});tex.colorSpace=THREE.SRGBColorSpace;tex.anisotropy=Math.min(renderer.capabilities.getMaxAnisotropy(),8);
const groundMat=software?new THREE.MeshStandardMaterial({map:tex,roughness:.95}):makeTerrain(tex,texture('lawn_v5',1),texture('field',1),texture('grass',88,'nor_gl'));

plane(0,0,400,250,groundMat,.04);
const grassMat=mat(0x879966,{kind:'grass'}), waterMat=mat(0x4b9997,{kind:'water'}), riverMat=mat(0x4d929a,{kind:'water',roughness:.23});
function outside(x,z,w,d,h=-.10){const t=texture('surround').clone();t.repeat.set(w/170,d/170);t.needsUpdate=true;const m=new THREE.MeshStandardMaterial({map:t,roughness:.96,color:0xffffff});m.userData.surround=true;plane(x,z,w,d,m,h)}
outside(-650,-600,650,1450);outside(0,-600,427,600);outside(0,250,427,600);outside(400,0,15,250,-.09);outside(447,-600,703,1450);plane(415,0,12,250,grassMat,-.09);plane(427,-600,20,1450,riverMat,-.18);
B(416,-150,6,550,.10,0x99938b,-.07); B(415,-150,1,550,.08,0xb4a58e,-.06);B(422,-150,1,550,.08,0xb4a58e,-.06);
for(let z=-146;z<400;z+=12)B(418.93,z,.14,6,.012,0xf4ecda,.05);
B(400,120,16,6,.12,0xc2ad8a,.02);
const riverbank=0x8a9b60;B(423,-150,4,550,.14,riverbank,-.08,0,{kind:'grass'});B(447,-150,4,550,.14,riverbank,-.08,0,{kind:'grass'});
// Rim: 2 m ditch, outer fence, inner grass berm; gate crossing preserved.
const berm=0x91a267;
for(const [x,z,w,d] of [[3,3,394,2],[3,245,394,2],[3,5,2,240],[395,5,2,115],[395,126,2,119]]) B(x,z,w,d,.32,berm,.04);
for(const [x,z,w,d] of [[1,1,398,2],[1,247,398,2],[1,3,2,244],[397,3,2,117],[397,126,2,121]])plane(x,z,w,d,waterMat,.06);
B(395,120,5,6,.28,0xb8a58a,.02);
function fence(x,z,w,d,entry=null,back=null,style='pen'){
 const height=style==='outer'?1.25:1.45, col=style==='outer'?0x657365:0x6c6a56, rail=style==='outer'?0x778477:0x8f846b;
 const side=(x1,z1,x2,z2,gap)=>{const l=Math.hypot(x2-x1,z2-z1),n=Math.ceil(l/(style==='outer'?5:3.5));for(let i=0;i<=n;i++){const t=i/n,xx=x1+(x2-x1)*t,zz=z1+(z2-z1)*t;if(gap && gap(xx,zz))continue;post(xx,zz,height,.065,col,.06)};for(let i=0;i<n;i++){const a=i/n,b=(i+1)/n,xx=x1+(x2-x1)*a,zz=z1+(z2-z1)*a,xx2=x1+(x2-x1)*b,zz2=z1+(z2-z1)*b;if(gap && gap((xx+xx2)/2,(zz+zz2)/2))continue;for(let h of [.48,1.05])beam(xx,h,zz,xx2,h,zz2,.045,rail)}};
 side(x,z,x+w,z,entry?(a)=>a>entry&&a<entry+5:null);side(x,z+d,x+w,z+d,back?(a)=>a>back&&a<back+5:null);side(x,z,x,z+d);side(x+w,z,x+w,z+d,style==='outer'?(a,b)=>b>119&&b<127:null);
}
fence(0,0,400,250,null,null,'outer');
for(const [s,side,a,L] of plan.fish){let x=side==='west'?1:a,z=side==='west'?a:1,w=side==='west'?2:L,d=side==='west'?L:2;plane(x,z,w,d,mat(0x64b4b1),.065);if(side==='west'){B(1,a,2,.3,1,0x66817b);B(1,a+L,2,.3,1,0x66817b)}else{B(a,1,.3,2,1,0x66817b);B(a+L,1,.3,2,1,0x66817b)}}
// Gable axes: roof two sloping boxes; walls & contrasting plinth.
function building(x,z,w,d,h,wall,roof,detail=true){
  B(x,z,w,d,.24,0x797c6b,.05);
  const barn=(x===137||x===187||x===267||x===287||x===327||x===242);
 if(!barn) B(x+.12,z+.12,w-.24,d-.24,h,wall,.29);
 else {
 B(x+.12,z+.12,w-.24,.16,h,wall,.29);B(x+.12,z+.12,.16,d-.24,h,wall,.29);
 for(let zz=z+.25;zz<=z+d-.2;zz+=3.1)B(x+w-.32,zz,.2,.20,h,0x656d65,.29);
 B(x+w-.30,z+.12,.18,d-.24,.65,wall,.29);
 for(let xx=x+.25;xx<=x+w-.2;xx+=3.1)B(xx,z+d-.32,.20,.20,h,0x656d65,.29);
 B(x+.12,z+d-.30,w-.24,.18,.56,wall,.29);
 B(x+.28,z+.28,w-.56,d-.56,.11,0x9b885e,.29);
 for(let j=0;j<Math.floor(d/2.6);j++)B(x+w-.85,z+.45+j*2.6,.53,2.15,.33,0x87918a,.42);
 }

  const rise=Math.min(w,d)*.18, len=Math.sqrt(Math.pow(w/2+.55,2)+rise*rise), ang=Math.atan2(rise,w/2+.55);
  batch(boxGeo,roof,x+w*.25-.15,h+.29+rise/2,z+d/2,len,.19,d+1.05,[0,0,ang]);
  batch(boxGeo,roof,x+w*.75+.15,h+.29+rise/2,z+d/2,len,.19,d+1.05,[0,0,-ang]);
  // end triangular infill
  let g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.Float32BufferAttribute([X(x),h+.29,Z(z),X(x+w),h+.29,Z(z),X(x+w/2),h+.29+rise,Z(z),X(x+w),h+.29,Z(z+d),X(x),h+.29,Z(z+d),X(x+w/2),h+.29+rise,Z(z+d)],3));g.computeVertexNormals();let gm=new THREE.Mesh(g,mat(wall,{side:THREE.DoubleSide}));gm.castShadow=true;gm.userData.upgradeGroup=batchGroup;scene.add(gm);
  // Industrial building details: metal standing seams, gutters, columns and actual door frames.
  for(let zz=z-.48;zz<z+d+.45;zz+=.68){beam(x-.48,h+.36,zz,x+w/2,h+.36+rise,zz,.035,roof);beam(x+w/2,h+.36+rise,zz,x+w+.48,h+.36,zz,.035,roof);}
  beam(x-.51,h+.32,z-.5,x-.51,h+.32,z+d+.5,.10,0x656d65);beam(x+w+.51,h+.32,z-.5,x+w+.51,h+.32,z+d+.5,.10,0x656d65);
  for(let zz of [z+.1,z+d-.1]){beam(x-.45,h+.30,zz,x+w/2,h+.30+rise,zz,.115,0x554f46);beam(x+w/2,h+.30+rise,zz,x+w+.45,h+.30,zz,.115,0x554f46);}
  if(barn){for(let zz=z+.16;zz<z+d;zz+=3.1){beam(x+.18,h+.22,zz,x+w-.18,h+.22,zz,.13,0x656d65);beam(x+.18,h+.22,zz,x+w/2,h+.22+rise,zz,.10,0x656d65);beam(x+w/2,h+.22+rise,zz,x+w-.18,h+.22,zz,.10,0x656d65);beam(x+w/2,h+.22,zz,x+w/2,h+.22+rise,zz,.075,0x656d65);}}
  if(detail&&!barn){
   const dw=w*.42,dx=x+(w-dw)/2,dh=Math.min(3.25,h-.36);
   B(dx,z+d-.026,dw,.11,dh,0x4b6666,.3);
   for(let y=.44;y<dh+.3;y+=.18)B(dx+.035,z+d+.091,dw-.07,.023,.018,0x77847d,y);
   for(let xx of [dx-.05,dx+dw])B(xx,z+d+.10,.10,.13,dh+.08,0x554f46,.3);
   B(dx-.06,z+d+.10,dw+.12,.13,.14,0x554f46,.3+dh);
   for(let k=1;k<Math.floor(d/3.2);k++){let zz=z+k*3.2;B(x-.06,zz,.1,1.6,1.0,0x73969a,1.25);for(let y of [1.18,2.25])B(x-.12,zz,.10,1.60,.08,0x4d4941,y);for(let zz2 of [zz,zz+.8,zz+1.6])B(x-.12,zz2,.12,.055,1.08,0x4d4941,1.2);}
  }
}
const turfMat=new THREE.MeshStandardMaterial({map:texture('lawn_v5',8),normalMap:texture('lawn_v5',8,'normal'),roughnessMap:texture('lawn_v5',8,'rough'),normalScale:new THREE.Vector2(.35,.35),roughness:.96,color:0x899b80});turfMat.userData.residentialTurf=true;
const lawnRects=[[112,20,30,5.8],[112,26,9.8,8.8],[112,35,1.9,12],[112,47.1,5.8,12.9],[122.5,47.1,6.2,12.9],[138,20,4,29]];
for(const [x,z,w,d] of lawnRects){const t=texture('lawn_v5').clone();t.repeat.set(w/1.5,d/1.5);t.needsUpdate=true;const m=turfMat.clone();m.map=t;for(const key of ['normalMap','roughnessMap'])if(m[key]){m[key]=m[key].clone();m[key].repeat.copy(t.repeat);m[key].needsUpdate=true;}plane(x,z,w,d,m,.075)}
const lawnDetail=software?null:createLawnDetail(scene,lawnRects,mobile,tex,fast);
let furnitureSites=[];
if(!useV5){
// Residence: exact L footprint, actual window openings and an open covered terrace.
const timber=0x815b46, stone=0xa99d83, blackwood=0x423c37, glass=0x73969a, dark=0x242c29, plaster=0xcabca2;
B(122,26,15,9,.45,stone,.08);B(129,35,8,9,.45,stone,.08);
// floors and ceilings, no full solid blocks behind the glazing
B(122.12,26.12,14.76,8.76,.14,0xa58867,.53);B(129.12,35,7.76,8.88,.14,0xa58867,.53);
const H=3.2, floor=.67;
B(122,26,15,.21,H,timber,floor);B(136.79,26,.21,18,H,timber,floor);B(129,43.79,8,.21,H,stone,floor);
B(122,26,.24,2.55,H,stone,floor);B(122,33.3,.24,1.7,H,stone,floor);
B(122,28.55,.24,4.75,.35,stone,floor);B(122,28.55,.24,4.75,.40,timber,3.47);
function windowX(x,z,len,base=1.02,height=2.45){
 B(x,z,.06,len,height,glass,base);for(let k=0;k<=Math.ceil(len/1.10);k++){let zz=z+k*len/Math.ceil(len/1.10);B(x-.055,zz,.15,.065,height+.09,dark,base-.045)}
 B(x-.06,z,.15,len,.075,dark,base-.045);B(x-.06,z,.15,len,.075,dark,base+height);
}
function windowZ(x,z,len,base=.88,height=2.60){
 B(x,z,len,.06,height,glass,base);for(let k=0;k<=Math.ceil(len/1.35);k++){let xx=x+k*len/Math.ceil(len/1.35);B(xx,z-.04,.065,.16,height+.09,dark,base-.045)}
 B(x,z-.04,len,.15,.075,dark,base-.045);B(x,z-.04,len,.15,.075,dark,base+height);
}
windowX(121.98,28.55,4.75);
B(122,34.78,1.05,.22,H,stone,floor);B(123.05,34.78,4.2,.22,.22,timber,floor);B(123.05,34.78,4.2,.22,.40,timber,3.47);windowZ(123.05,34.93,4.2);
B(127.25,34.78,1.0,.22,H,timber,floor);
B(128.25,34.78,.75,.22,H,stone,floor);
B(129,35,.22,.7,H,stone,floor);B(129,35.7,.22,7.25,.21,timber,floor);B(129,35.7,.22,7.25,.65,timber,3.22);windowX(128.98,35.7,7.25,.88,2.34);
B(129,42.95,.22,1.05,H,stone,floor);
for(let z=26.03;z<28.45;z+=.17) B(121.96,z,.08,.07,3.17,0x725642,.67);
for(let z=35.15;z<43.75;z+=.20)B(137.02,z,.07,.095,3.2,0x725642,.67);
for(let j=0;j<6;j++)B(122.03+j*.16,34.73,.075,.07,3.18,0x725642,.67);

// Interior partitions and furniture visible through window; not a final floor plan.
B(126.98,26.3,.14,5.6,H,0xd4c9b5,floor);B(129.30,32.4,7.1,.14,H,0xd4c9b5,floor);
B(123.0,29.1,3.1,.84,.42,0xb2b3a4,.76);B(123.0,29.12,3.1,.20,.66,0xb2b3a4,.99);
B(123.35,30.65,1.65,.72,.09,timber,1.12);for(let xx of [123.45,124.85])for(let zz of [30.72,31.24])post(xx,zz,.45,.035,dark,.68);
B(132.8,37.1,2.0,.86,.54,0xb8a88d,.7);B(132.8,37.12,2.0,.18,.52,0xb8a88d,1.1);
B(131.1,39.5,2.8,.58,1.5,0x9e7857,.68);for(let k=0;k<4;k++){B(131.1,39.5,2.8,.61,.08,blackwood,1.0+k*.36);for(let i=0;i<11;i++)B(131.18+i*.235,39.53,.18,.30,.27,[0xb49b75,0x816a4c,0x607d6c,0xa18c67][i%4],1.08+k*.36)}
// Low asymmetrical overhanging roof. Fascia around edges, integral terrace roof.
batch(boxGeo,0x423c37,129.5,5.05,30.55,17.40,.25,11.5,[.26,0,0]);
batch(boxGeo,0x9e7857,129.5,4.87,30.55,17.24,.12,11.3,[.26,0,0]);
// Clerestory between the room height and roof; continuous deep eaves.
for(let z=26.1;z<35;z+=.36){let y=4.74-(z-30.55)*.26, h=y-3.87;if(h>.03){B(122,z,.20,.36,h,blackwood,3.87);B(136.8,z,.20,.36,h,blackwood,3.87);}}
B(122,26,15,.21,2.02,timber,3.87);
for(let zz of [27.1,31.0,34.5]){let y=4.74-(zz-30.55)*.26;beam(121.0,y,zz,138.0,y,zz,.16,blackwood);}
for(let z=25.75;z<=35.3;z+=.58)beam(121.15,5.18-(z-30.55)*.26,z,137.85,5.18-(z-30.55)*.26,z,.023,0x363d38);
B(121.28,34.67,8.0,2.34,.18,0x423c37,3.87);B(121.28,36.95,8.0,.17,.22,0x423c37,3.86);
for(let x of [121.5,128.85])B(x,36.7,.21,.21,3.3,0x725642,.60);
B(128.82,34.82,8.38,9.40,.28,0x4d4941,3.87);B(129.08,35.06,7.83,8.82,.10,0xa58867,4.15);
for(let i=0;i<=8;i++)post(129.17+i*.94,43.65,1.03,.042,dark,4.25);
for(let i=0;i<=9;i++)post(136.8,35.16+i*.94,1.03,.042,dark,4.25);
for(let y of [4.65,5.27]){beam(129.17,y,43.65,136.8,y,43.65,.035,dark);beam(136.8,y,35.16,136.8,y,43.65,.035,dark)}
// Deck boards and stone steps. Real textured furniture assets, with simple compatibility proxies.
// Open court: social deck is L-shaped with a real lawn, flower border and stepping-stone garden.
B(114,35,12,6,.26,0x6d5341,.08);B(120,41,6,5,.26,0x6d5341,.08);
for(let i=0;i<79;i++){let co=[0x8e6949,0x9b7653,0x8a674b,0x987354][i%4];B(114+i*.152,35,.146,6,.045,co,.34)}
for(let i=0;i<39;i++){let co=[0x8e6949,0x9b7653,0x8a674b,0x987354][i%4];B(120+i*.152,41,.146,5,.045,co,.34)}
{const t=texture('lawn_v5').clone();t.repeat.set(4,3.2);t.needsUpdate=true;let m=turfMat.clone();m.map=t;plane(114,41,6,5,m,.075);}
for(let i=0;i<15;i++){B(114,41+i*.33,.45,.31,.18,stone,.08);B(114.06,41+i*.33,.33,.31,.035,0x665440,.26);}
for(let i=0;i<15;i++){B(114+i*.40,45.9,.38,.65,.18,stone,.08);B(114+i*.40,45.96,.38,.51,.035,0x665440,.26);}
for(let i=0;i<5;i++)B(118.4,41.45+i*.90,1.22,.64,.085,stone,.075,0.03*(i%3-1));
// Deep timber pergola shading seating, with an open garden-facing view.
for(let x of [114.35,119.6])for(let z of [35.6,40.8])B(x,z,.18,.18,2.95,blackwood,.36);
for(let z of [35.55,40.75])beam(114.3,3.34,z,120.2,3.34,z,.22,blackwood);
for(let i=0;i<17;i++){let x=114.35+i*.345;beam(x,3.49,35.4,x,3.49,41.05,.11,timber)}
for(let i=0;i<3;i++)B(118,46.05+i*.6,3.2,.58,.30-i*.09,stone,.025);
furnitureSites=[
 ['sofa',116.6,37.8,.385,1.15,0],['armchair',118.6,39.3,.385,1.04,1.55],['armchair',114.8,39.3,.385,1.04,-1.55],['coffee',116.7,39.2,.385,1.25,1.57],
 ['outdoor',122.2,42.0,.385,1.44,1.57],['outdoor',122.2,44.5,.385,1.44,1.57],
 ['armchair',130.5,37.4,4.25,1,1.2],['armchair',130.5,39.2,4.25,1,1.2],['coffee',131.8,38.4,4.25,.9,0],
 ['potted',120,36.3,.385,3.0,0],['potted',114.9,45.8,.385,3.5,1.57],['potted',125.3,46.2,.385,3.5,0],['potted',135.9,42.6,4.25,2.4,0]
];
if(software){for(const [name,x,z,y,k,r] of furnitureSites){if(name==='potted'){post(x,z,.45,.28,0x927159,y);O(x,y+.66,z,.35,.35,.35,0x668a49,icoGeo);}else if(name==='coffee'){B(x-.4,z-.3,.8,.6,.15,timber,y+.4)}else{B(x-.4,z-.36,name==='sofa'?1.8:.78,.76,.2,0xd2c3a0,y+.39);B(x-.4,z-.36,name==='sofa'?1.8:.78,.12,.55,0xd2c3a0,y+.51)}}}
// Stone garden borders, planters and warm outdoor fixtures. Keep deck, walk and building extents clear.
for(let j=0;j<8;j++){B(112.8,35+j*1.49,.65,1.36,.38,0x978979,.08);B(112.87,35.07+j*1.49,.51,1.21,.04,0x76644a,.46)}
for(let x of [122.50,127.74,129.25]){B(x,34.55,.19,.16,.36,dark,2.20);B(x+.035,34.50,.12,.1,.26,0xeac381,2.25)}
for(let k=0;k<7;k++)B(118.2,48.4+k*.72,3.6,.56,.09,stone,.05);
}
batchGroup='garage';building(130,50,12,8,2.8,0x958674,0x554f46);batchGroup='';
function car(x,z,c,scale=1){
 B(x+.08,z+.13,1.84*scale,4.2*scale,.58*scale,c,.31);batch(sphereGeo,c,x+1.0*scale,.90*scale,z+1.4*scale,.93*scale,.27*scale,1.35*scale);
 batch(sphereGeo,0x354d55,x+1.0*scale,1.08*scale,z+2.2*scale,.80*scale,.42*scale,1.38*scale);
 for(let xx of [x+.08*scale,x+1.88*scale])for(let zz of [z+.81*scale,z+3.31*scale]){batch(cylGeo,0x282d2e,xx,.39*scale,zz,.38*scale,.24*scale,.38*scale,[0,0,Math.PI/2]);batch(cylGeo,0x8b9392,xx+(xx>x+1?.13:-.13),.39*scale,zz,.19*scale,.024,.19*scale,[0,0,Math.PI/2]);}
 for(let xx of [x+.18,x+1.36]){B(xx,z+.1,.42,.08,.20,0xc8d7da,.58);B(xx,z+4.29,.42,.08,.17,0xb34a38,.62)}
}
batchGroup='sedan';car(130,60,0x6c7d82);batchGroup='family';car(133,60,0xbdb8a2);batchGroup='offroad';car(136,60,0x5d6c43);batchGroup='';
for(let j=0;j<4;j++){batchGroup=['vario','trail','sport','touring'][j];const x=140+j*.9,z=58.8,c=[0x728890,0x668b43,0xb45942,0x435c70][j];B(x,z,.55,1.85,.45,c,.30);B(x+.10,z+.65,.35,.7,.14,0x414640,.77);for(let zz of [z+.22,z+1.6])O(x+.27,.28,zz,.15,.28,.28,0x333b36);post(x+.27,z+.22,.89,.08,0x505d58);}
batchGroup='';
if(!useV5){
// farm and bank structures
building(175,132,10,20,4.9,0xbba481,0x746352);building(185,132,15,20,5.6,0xb49b75,0x82664b);
// Modular silage bunker: freestanding concrete retaining panels and sealed, weighed agricultural film.
for(let x of [201,208,214])for(let z of [134,140,146]){
 B(x,z,5,4,.18,0xb2b4a5,.08);
 B(x,z,.18,4,.92,0x978979,.25);B(x+4.82,z,.18,4,.92,0x978979,.25);B(x,z,5,.18,.92,0x978979,.25);
 const v=[],uv=[],ind=[],nx=16,nz=12;
 for(let j=0;j<=nz;j++)for(let i=0;i<=nx;i++){let u=i/nx,t=j/nz,a=x+.2+4.60*u,b=z+.18+3.66*t,y=.34+.75*Math.pow(Math.sin(Math.PI*u),.30)*Math.pow(Math.sin(Math.PI*t),.22)+.025*Math.sin(i*9.1+j*5.4);v.push(X(a),y,Z(b));uv.push(u,t)}
 for(let j=0;j<nz;j++)for(let i=0;i<nx;i++){let k=j*(nx+1)+i;ind.push(k,k+nx+1,k+1,k+1,k+nx+1,k+nx+2)}
 let g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.Float32BufferAttribute(v,3));g.setAttribute('uv',new THREE.Float32BufferAttribute(uv,2));g.setIndex(ind);g.computeVertexNormals();let mesh=new THREE.Mesh(g,mat(0x39423b,{roughness:.56,side:THREE.DoubleSide}));mesh.castShadow=true;mesh.receiveShadow=true;scene.add(mesh);
 for(let i=0;i<4;i++)for(let j=0;j<3;j++){let xx=x+.75+i*1.17,zz=z+.58+j*1.37;let u=(xx-x-.2)/4.6,t=(zz-z-.18)/3.66;
  let y=.34+.75*Math.pow(Math.sin(Math.PI*u),.30)*Math.pow(Math.sin(Math.PI*t),.22);
  batch(cylGeo,0x292e2b,xx,y+.045,zz,.22,.12,.22);batch(cylGeo,0x50534c,xx,y+.103,zz,.12,.012,.12);}
}
B(175,152,30,10,.1,0xc8aa75,.04);for(let i=0;i<5;i++)for(let j=0;j<2;j++){let xx=178+i*4.8,zz=154+j*3;B(xx,zz,3.8,2.7,.025,0x78684d,.15);for(let k=0;k<12;k++)B(xx+.08+k*.30,zz+.08,.27,2.52,.035,[0xb6a05d,0xbdab6a,0xbba35e][k%3],.18);}
building(322,27,12,20,4.5,0xa99b7c,0x656d65);building(336,27,10,12,4.2,0xb28d64,0x73635a);B(347,27,11,10,.12,0x999a89,.05);
building(302,27,10,12,4,0xb7a287,0x77847d);building(314,27,5,12,3.5,0xb4a693,0x8a8a7b);building(276,27,6,10,3.1,0x99b0a2,0x577f71);building(284,27,4,6,3.0,0xb1c0a9,0x6b8a77);building(290,27,8,8,3.2,0xb3c0a5,0x6e8c7b);
for(const y of [39,42,45,48])for(const x of [276,288]){B(x,y,10,2,.18,0x6c9da2,.07);plane(x+.15,y+.15,9.7,1.7,mat(0x518b61),.27)}
building(147,82,16,20,4.4,0xc5b29a,0x746d5e);
B(243,132,15,14,.35,0xb2c1b0,.05);B(245,134,11,10,1.0,0x8aa29a,.42);plane(245.4,134.4,10.2,9.2,waterMat,1.43);
building(97,222,12,12,3.4,0xa99a80,0x81715d);B(111,222,12,12,.3,0x887c60,.04);B(341,226,24,9,.22,0x9db3a2,.05);B(343,228,10,5,.6,0x8ca4a0,.25);plane(343.2,228.2,9.6,4.6,waterMat,.87);
// pens, separate access, roofs and paddock fences.
building(137,177,14,20,4.2,0xc2b4a0,0x747565);building(151,177,8,8,3.2,0xd1d7c8,0x7d8b81);building(151,187,6,6,2.4,0xc8b18d,0x857057);
building(187,182,10,12,3.4,0xbcad91,0x82765c);building(198,182,6,6,2.3,0xd6c3a2,0x8d7c61);
building(267,137,10,6,2.6,0xc7ad89,0x896849);building(242,190,5,3,2.25,0xc7ad89,0x876d50);
building(287,192,8,6,2.8,0xb5b69c,0x777c64);building(327,192,6,5,2.8,0xc1c1a0,0x758372);
for(const [x,z,w,d] of [[290,202,12,10],[330,203,10,8]]){B(x-.2,z-.2,w+.4,d+.4,.18,0x8da28d,.05);plane(x,z,w,d,waterMat,.26)}
building(352,173,7,7,2.8,0xc4b292,0x877b65);building(362,173,6,7,2.8,0xc4b292,0x877a67);
}
for(const [name,entry,back] of [['sapi',150,150],['domba',197,197],['ayam',280,null],['kalkun',245,245],['itik',295,295],['angsa',335,335],['isolation',355,null]]){const [x,z,w,d]=plan.zones[name];fence(x,z,w,d,entry,back)}
fence(137,200,15,27);fence(153,200,15,27);fence(187,197,12,30);fence(200,197,13,30);
for(let x of [267,280])fence(x,146,12,17);
// Crop morphology: wedge-profile curved blades and broad leaves, multiple plants per cell.
// No toy spheres: every visible leaf is a curved surface.
function cropGeometry(type,count=1,span=1,segments=null){
 const v=[],uv=[],idx=[],c=type==='maize'?9:type==='grass'?8:7,steps=segments|| (software?3:(typeof window==='undefined'?8:5));
 for(let n=0;n<count;n++){
  let den=Math.ceil(Math.sqrt(count)),ix=n%den,iz=Math.floor(n/den),x=(ix+.5)/den*span-span/2,z=(iz+.5)/den*span-span/2,scale=.76+.42*Math.sin(n*24.73+2)**2;
  for(let j=0;j<c;j++){
   let a=j*2.399+n*1.479,dx=Math.cos(a),dz=Math.sin(a),base=type==='maize'?(.12+j*.105)*scale:type==='grass'?.015:.07*scale,
   L=(type==='grass'?.48:type==='maize'?.82:.29)*scale*(.83+.21*Math.sin(j*4.3)**2),W=(type==='grass'?.021:type==='maize'?.052:.13)*scale;
   const start=v.length/3;
   for(let i=0;i<=steps;i++){let t=i/steps;
    let taper=(type==='grass'?Math.pow(1-t,.65):Math.pow(Math.sin(Math.PI*t),.75))*.97+.025;
    let curve=type==='maize'?L*(.62*Math.sin(Math.PI*t*.88)-.24*t*t):type==='grass'?L*(1.16*Math.sin(t*1.72)-.19*t*t):L*(.46*Math.sin(t*2.7));
    let spread=L*(type==='grass'?t*.57:type==='maize'?t*.83:t);
    for(let k=0;k<3;k++){let q=k-1,rib=.022*(1-Math.abs(q))*Math.sin(Math.PI*t);v.push(x+dx*spread-dz*W*q*taper,base+curve+rib-.07*Math.abs(q)*Math.sin(Math.PI*t),z+dz*spread+dx*W*q*taper);uv.push(k/2,t);}
   }
   for(let k=0;k<steps;k++)for(let w=0;w<2;w++){let i=start+k*3+w;idx.push(i,i+1,i+4,i,i+4,i+3)}
  }
  if(type==='maize'){
   // Slender upright stalks and light tassels, visible from ground level.
   const start=v.length/3;for(let j=0;j<5;j++){let a=j*2*Math.PI/5;v.push(x+Math.cos(a)*.018,.02,z+Math.sin(a)*.018,x+Math.cos(a)*.013,1.36*scale,z+Math.sin(a)*.013);uv.push(.5,0,.5,1);}
   for(let j=0;j<5;j++){let a=start+j*2,b=start+(j+1)%5*2;idx.push(a,b,b+1,a,b+1,a+1)}
  }
 }
 const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.Float32BufferAttribute(v,3));g.setAttribute('uv',new THREE.Float32BufferAttribute(uv,2));g.setIndex(idx);g.computeVertexNormals();return g;
}
const cropCount=fast?2:4;const cropGrass=cropGeometry('grass',cropCount,1.65),cropMaize=cropGeometry('maize',cropCount,1.65),cropBroad=cropGeometry('broad',cropCount,1.65),veg=cropGeometry('broad',2,.27);
const nativeLOD=typeof window!=='undefined'&&!software,lowCrop=nativeLOD?(fast?[cropGeometry('grass',1,1.65,1),cropGeometry('maize',1,1.65,1),cropGeometry('broad',1,1.65,1)]:[cropGeometry('grass',2,1.65,2),cropGeometry('maize',2,1.65,2),cropGeometry('broad',2,1.65,2)]):[cropGrass,cropMaize,cropBroad];
if(!useV5){
const film={greenhouseFilm:true},smith=0x6c7977,ghMat=0xd0e9df;
for(let x=70;x<110;x+=10){
 B(x+.05,75.05,9.90,24.90,.10,0xa99b7c,.05);
 for(let j=0;j<4;j++){let bx=x+.52+j*2.13;B(bx,75.65,1.43,23.7,.18,0x75634d,.14);
  for(let z=76;z<99.7;z+=.45){batch(veg,0xc4e2ac,bx+.47,.34,z,1.25,.92,1.25,[0,z*1.1,0],{kind:'cropLeaf'});batch(veg,0xd9efb8,bx+1.0,.34,z,1.18,.84,1.2,[0,z*1.4,0],{kind:'cropLeaf'});}
  for(let i=0;i<2;i++)beam(bx+.35+i*.72,.33,75.7,bx+.35+i*.72,.33,99.4,.035,0x313e34);
 }
 for(let z=75;z<=100.01;z+=2.5){post(x+.08,z,2.65,.055,smith);post(x+9.92,z,2.65,.055,smith);beam(x+.08,2.65,z,x+5,4.25,z,.085,smith);beam(x+5,4.25,z,x+9.92,2.65,z,.085,smith);beam(x+.08,2.65,z,x+9.92,2.65,z,.055,smith);beam(x+5,2.65,z,x+5,4.25,z,.05,smith);beam(x+2.6,2.65,z,x+5,4.25,z,.05,smith);beam(x+7.4,2.65,z,x+5,4.25,z,.05,smith);}
 for(let i=0;i<=8;i++){const lx=x+i*1.25,ly=2.65+1.6*(1-Math.abs(i-4)/4);beam(lx,ly,75,lx,ly,100,.045,smith);}
 for(let xx of [x+.08,x+9.92]){for(let y of [.24,1.1,2.65])beam(xx,y,75,xx,y,100,.052,smith);for(let z of [75,97.5])beam(xx,.12,z,xx,2.65,z+2.5,.045,smith);}
 for(let z of [75.03,99.94]){
  for(let xx of [x+.1,x+3.85,x+6.15,x+9.9])post(xx,z,2.65,.05,smith);
  B(x+.12,z,3.70,.025,2.50,ghMat,.16,0,film);B(x+6.19,z,3.69,.025,2.50,ghMat,.16,0,film);
  beam(x+3.85,2.25,z,x+6.15,2.25,z,.07,smith);B(x+3.83,z-.025,.055,.055,2.32,smith,.09);B(x+6.12,z-.025,.055,.055,2.32,smith,.09);
 }
 for(let xx of [x+.035,x+9.935])B(xx,75,.03,25,2.50,ghMat,.17,0,film);
 const l=Math.hypot(5,1.6);batch(boxGeo,ghMat,x+2.5,3.45,87.5,l,.025,25,[0,0,.31],film);batch(boxGeo,ghMat,x+7.5,3.45,87.5,l,.025,25,[0,0,-.31],film);
}
// // Agrivoltaic: posts elevated, grass clear beneath and between.
for(let x of [352,360,368])for(let z=74;z<116;z+=7){
 for(let dx of [.5,3.5])for(let dz of [.55,4.45])post(x+dx,z+dz,2.9,.08,0x737e77);
 batch(boxGeo,0x264b70,x+2,3.1,z+2.5,4.1,.12,5.1,[.12,0,0],{metalness:.3,roughness:.34});
 for(let j=1;j<8;j++)beam(x+j*.5,3.45,z,x+j*.5,2.85,z+5,.025,0x8499ab);for(let j=1;j<10;j++)beam(x,3.45-j*.06,z+j*.5,x+4,3.45-j*.06,z+j*.5,.018,0x8499ab);
}
B(346,73,4,7,2.7,0x9ba8a1,.04);
}
// Clean feed mill vehicles and hand implements
if(!useV5)car(337,47,0x6b8f47,1.15);
// Animal forms: distinct species, exact planned counts.
let seed=62419;function rand(){seed=(seed*1664525+1013904223)>>>0;return seed/4294967296}
const animalSites=[];
function animals(n,x,z,w,d,type){
 for(let i=0;i<n;i++){const col=Math.ceil(Math.sqrt(n*w/d)),row=Math.ceil(n/col),xx=x+(i%col+.5)*w/col+(rand()-.5)*Math.min(.5,w/col*.25),zz=z+(Math.floor(i/col)+.5)*d/row+(rand()-.5)*Math.min(.5,d/row*.25),a=rand()*Math.PI*2;
 animalSites.push({x:xx,z:zz,type,rot:a});if(useV5)continue;
 const ca=Math.cos(a),sa=Math.sin(a),local=(lx,lz)=>[xx+lx*ca+lz*sa,zz-lx*sa+lz*ca];
 function lump(lx,hy,lz,sx,sy,sz,c,r=0,geo=sphereGeo){let [px,pz]=local(lx,lz);O(px,hy,pz,sx,sy,sz,c,geo,[r,a,0]);}
 function leg(lx,ly,lz,tx,ty,tz,r,c){const p=local(lx,lz),q=local(tx,tz);branch(p[0],ly,p[1],q[0],ty,q[1],r,c)}
 if(type==='cow'||type==='sheep'){
 const sheep=type==='sheep',s=sheep?.54:1,coat=sheep?0xe6e3d5:0xe8e8df,head=sheep?0x504944:0x454847;
 lump(0,1.03*s,0,.49*s,.54*s,1.10*s,coat);lump(0,1.01*s,-.65*s,.47*s,.49*s,.55*s,coat);lump(0,1.13*s,.62*s,.42*s,.49*s,.58*s,coat);
 lump(0,1.21*s,.86*s,.29*s,.47*s,.47*s,head,-.25);
 lump(0,1.31*s,1.14*s,.23*s,.29*s,.38*s,head,.2);lump(0,1.19*s,1.37*s,.23*s,.18*s,.19*s,sheep?0x47413d:0x807c70);
 for(let dx of [-.32,.32])for(let dz of [-.67,.67]){
 leg(dx,.83*s,dz*s,dx*.91,.36*s,(dz+.08)*s,.101*s,coat);
 leg(dx*.91,.36*s,(dz+.08)*s,dx*.91,.09*s,dz*s,.061*s,head);
 lump(dx*.91*s,.09*s,dz*s,.082*s,.09*s,.12*s,0x303431)
 }
 for(const dx of [-1,1]){lump(dx*.28*s,1.49*s,1.08*s,.18*s,.095*s,.11*s,head);lump(dx*.175*s,1.40*s,1.31*s,.035*s,.034*s,.035*s,0x171e1d);}
 leg(0,1.29*s,-.95*s,0,.68*s,-1.22*s,.036*s,head);
 if(!sheep){lump(0,.63,-.50,.22,.16,.26,0xc9a1a0);for(let j=0;j<3;j++){const px=(j%2?-.42:.42),pz=-.55+j*.55;lump(px,1.06,pz,.08,.27,.30,0x343b39);}}
 }else{
 let s=type==='turkey'?.68:type==='goose'?.61:type==='duck'?.47:.38,body=type==='hen'?(i%3?0xa56e3b:0xe7dcbd):type==='duck'?0xb49469:type==='goose'?0xf0eee6:0x6a5140,beak=0xd59a36,neck=type==='goose'?1.05:type==='duck'?.64:.62;
 lump(0,.56*s,0,.47*s,.41*s,.67*s,body);lump(0,.60*s,-.42*s,.35*s,.34*s,.53*s,body,-.35);lump(0,neck*s,.45*s,.19*s,.41*s,.20*s,body,-.18);lump(0,(neck+.34)*s,.57*s,.21*s,.23*s,.26*s,body);
 lump(0,(neck+.29)*s,.78*s,.13*s,.09*s,.29*s,beak);for(let dx of [-1,1]){lump(dx*.17*s,(neck+.39)*s,.68*s,.034*s,.04*s,.04*s,0x20221b);lump(dx*.38*s,.58*s,-.05*s,.15*s,.27*s,.55*s,body);}
 for(let dx of [-.13,.13]){leg(dx*s,.37*s,0,dx*s,.06*s,.03*s,.025*s,beak);lump(dx*s,.035*s,.12*s,.083*s,.03*s,.17*s,beak);}
 if(type==='hen')lump(0,(neck+.57)*s,.57*s,.055*s,.12*s,.10*s,0xae4027);
 if(type==='turkey')for(let k=0;k<9;k++){let ang=(k-4)*.18;lump(Math.sin(ang)*.55*s,.95*s,-.5*s,.13*s,.68*s,.12*s,0x796253,ang);}
 }
 }
}
animals(10,138,201,30,24,'cow');animals(24,187,198,25,27,'sheep');animals(100,267,147,25,15,'hen');animals(50,286,215,28,8,'duck');animals(20,326,214,23,9,'goose');animals(2,242,197,11,10,'turkey');
// Tree morphology with real points. Tree heights are a concept after growth; no guaranteed mature height.
const leafOpts={kind:'foliage'};function branch(x,y,z,x2,y2,z2,r,col=0x725642){let v=new THREE.Vector3(x2-x,y2-y,z2-z),q=new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0,1,0),v.clone().normalize()),e=new THREE.Euler().setFromQuaternion(q);batch(cylGeo,col,(x+x2)/2,(y+y2)/2,(z+z2)/2,r,v.length(),r,[e.x,e.y,e.z])}
const treeSites=[],specialSites=[],upgradeSites=[];let treeSiteSerial=0;
function shadeTree(x,z,h,crown,c){
 const rot=rand()*6.283,variant=treeSiteSerial++%3===0?0:1;if(batchGroup==='Mangga kompak')upgradeSites.push({x,z,h,crown,rot,species:batchGroup});else treeSites.push({x,z,h,crown,rot,variant});
 batch(leafGeo,0xffffff,x,h*.53,z,crown*2.3,h*1.18,crown*2.3,[0,rot,0],{kind:variant?'treePhoto2':'treePhoto'});
}
// Curved palm rachis and many individual leaflets, tapered toward the tip.
function foliageGeometry(type){
 const P=[],U=[];const tri=(a,b,c)=>{P.push(...a,...b,...c);U.push(0,0,1,0,.5,1)};
 if(type==='palm'){
 const curve=t=>.34*Math.sin(Math.PI*t)-.36*t*t;
 for(let j=0;j<21;j++){let t=.09+j*.041,span=.23*Math.sin(Math.PI*t)*(.95-.34*t)+.025;
  for(const sign of [-1,1]){
   let v0=[t,curve(t),0],v1=[t+.066,curve(t)-.012,0],mid=[t+.08,curve(t)-span*.12,sign*span*.62],tip=[t+.16,curve(t)-span*.4,sign*span],edge=[t+.10,curve(t)-span*.12,sign*span*.60];
   tri(v0,v1,mid);tri(v1,edge,mid);tri(mid,edge,tip);
  }
 }
 }else {
  for(let i=0;i<16;i++){let t=i/16,u=(i+1)/16;let width=t=>.19*Math.pow(Math.sin(Math.PI*t),.75)*(1-.28*t),curve=t=>.28*Math.sin(Math.PI*t)-.42*t*t;for(let sign of [-1,1]){
   const a=[t,curve(t),0],b=[u,curve(u),0],c=[u,curve(u)-width(u)*.18,sign*width(u)],d=[t,curve(t)-width(t)*.18,sign*width(t)];tri(a,b,c);tri(a,c,d);}
  }
 }
 const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.Float32BufferAttribute(P,3));g.setAttribute('uv',new THREE.Float32BufferAttribute(U,2));g.computeVertexNormals();return g
}
const frondGeo=foliageGeometry('palm'),bananaGeo=foliageGeometry('banana');
function palm(x,z,h,c,banana=false){
 const trunk=banana?0x7e9550:0x927159;
 post(x,z,h*.96,h*(banana?.036:.021),trunk);if(!banana)for(let y=.5;y<h*.9;y+=.5)batch(cylGeo,0x78694d,x,y,z,h*.022,.08,h*.022);
 for(let j=0;j<(banana?9:15);j++){let a=j*Math.PI*2/(banana?9:15)+rand()*.27;let k=h*(banana?.64:.60)*(0.83+rand()*.26);
  batch(banana?bananaGeo:frondGeo,[c,0x3c7843,0x649942,0x54873d][j%4],x,h-.04,z,k,k,k,[0,a,banana?.23-(j%3)*.24:.13-(j%3)*.13],{side:THREE.DoubleSide,roughness:.76});
  branch(x,h-.05,z,x+Math.cos(a)*k*.42,h+.10*k,z-Math.sin(a)*k*.42,.022*k,0x668e46);
 }
}
function bamboo(x,z){
 for(let i=0;i<8;i++){let a=i*2.399,r=.45+rand()*.85,xx=x+Math.cos(a)*r,zz=z+Math.sin(a)*r,h=6.7+rand()*3.1,dx=(rand()-.5)*1.4,dz=(rand()-.5)*1.4;
  branch(xx,.08,zz,xx+dx,h,zz+dz,.055,0x8ca35c);
  for(let j=1;j<Math.floor(h/.54);j++){let t=j*.54/h;post(xx+dx*t,zz+dz*t,.065,.061,0x718d4c,j*.54)}
  for(let j=0;j<6;j++){let t=.52+j*.071,aa=a+j*2.399,ex=xx+dx*t+Math.cos(aa)*(.55+rand()*.48),ez=zz+dz*t+Math.sin(aa)*(.55+rand()*.48),ey=h*t+.45;
   branch(xx+dx*t,h*t,zz+dz*t,ex,ey,ez,.015,0x6e884b);
   batch(frondGeo,0x58834a,ex,ey,ez,.74,.48,.74,[0,aa,.22],{side:THREE.DoubleSide});batch(leafGeo,0xffffff,ex,ey+.16,ez,.76,.58,.76,[0,aa,0],leafOpts);
  }
 }
}
for(const p of plan.points){let x=p.x,z=p.y,c=p.category;batchGroup=['Pepaya California','Buah naga','Mangga kompak'].includes(p.species)?p.species:'';if(batchGroup&&p.species!=='Mangga kompak')upgradeSites.push({x,z,rot:0,species:p.species});
 if(c==='lebah'){B(x-.4,z-.3,.8,.6,.48,0xd6ac59,.9);post(x,z,.91,.09,0x76644a)}
 else if(c==='kayu')shadeTree(x,z,15,p.r,0x47754b);
 else if(c==='naungan')shadeTree(x,z,9.4,p.r,0x568650);
 else if(c==='sagu'){specialSites.push({x,z,type:'palm',species:p.species,rot:rand()*6.283});if(!useV5)palm(x,z,8,0x51914d);}
 else if(c==='bambu'){specialSites.push({x,z,type:'bamboo',species:p.species,rot:rand()*6.283});if(!useV5)bamboo(x,z);}
 else if(c==='pisang'){specialSites.push({x,z,type:'banana',species:p.species,rot:rand()*6.283});if(!useV5)palm(x,z,3.0,0x639546,true);}
 else if(c==='pepaya'){post(x,z,3.1,.09,0x8e9673);palm(x,z,3.15,0x7fa953);for(let i=0;i<4;i++)O(x+Math.cos(i*1.57)*.18,2.35,z+Math.sin(i*1.57)*.18,.13,.22,.13,0xc9b54d)}
 else if(c==='naga'){post(x,z,1.8,.10,0x88856e);for(let i=0;i<10;i++){let a=i*2.399,dx=Math.cos(a),dz=Math.sin(a);let c=[0x4c853e,0x568d49,0x638f4f][i%3];branch(x,1.76,z,x+dx*.48,1.79,z+dz*.48,.065,c);branch(x+dx*.48,1.79,z+dz*.48,x+dx*.72,1.54,z+dz*.72,.063,c);branch(x+dx*.72,1.54,z+dz*.72,x+dx*.77,.94+(i%3)*.12,z+dz*.77,.058,c);}}
 else if(c==='hias'){shadeTree(x,z,p.species==='Pucuk merah'?2.25:1.35,p.species==='Pucuk merah'?1.03:.68,0x568650);}
 else shadeTree(x,z,p.species==='Rambutan'?9.0:p.species==='Mangga kompak'?6.5:p.species==='Sawo'?7.5:p.zone.startsWith('H -')?5.5:4.8,p.r,0x68884b);
}
batchGroup='';
const flowerSites=[];for(const f of plan.beds){for(let i=0;i<f.qty;i++){let xx=f.x+rand()*f.w,zz=f.y+rand()*f.h,k=.70+rand()*.46,r=rand()*6.28;flowerSites.push({x:xx,z:zz,k,r,variant:i%3});
 if(software){batch(leafGeo,0xffffff,xx,.20,zz,.30,.32,.30,[0,r,0],leafOpts);O(xx,.33,zz,.075,.026,.075,[0xdc9c5d,0xefc95f,0xe29a9c,0xbe76a5][i%4],sphereGeo)}
}}
if(useV5){shadeTree(113,29,11,5.1,0x568650);shadeTree(112.5,55,10.5,5.0,0x568650);}
// Surroundings: natural scale context, no surveyed terrain. Low density farther from plot.
for(let z=-205;z<465;z+=13)for(let x=-190;x<655;x+=13){if((x>-18&&x<410&&z>-18&&z<270)||(x>410&&x<464))continue;if(rand()<.22)continue;shadeTree(x+rand()*7,z+rand()*7,10+rand()*10,4.5+rand()*3.3,0x568650);}
// Fine garden vegetation for close shots. No grass on footpaths or structures.
if(!software){for(let i=0;i<3800;i++){let x=108+rand()*35,z=17+rand()*45;
 if((x>=121.5&&x<=137.5&&z>=25.5&&z<=44.5)||(x>=113.5&&x<=126.5&&z>=34.5&&z<=47.5&&!(x>114.5&&x<119.7&&z>41.1&&z<45.8&&!(x>118.2&&x<119.7)))||(x>=129.5&&z>=49.5)||(x>117.5&&x<122.5&&z>46&&z<54))continue;
 rand();rand(); /* preserve seeded downstream placements; replaced by dense curved lawn blades */}}
// GPU instance tufts are synchronized to the Rev07 cultivable-cell raster.
{let rowIndex=0;for(const [x,z,kind,spacing,rot] of plantRows){if(fast&&(rowIndex++%4)!==0)continue;const grass=kind==='grass'||kind==='solarforage'||kind==='sela_feed',maize=kind==='feedcrop';const col=maize?0xc1de9c:grass?0xa5d891:0xb8dda1,geo=maize?lowCrop[1]:grass?lowCrop[0]:lowCrop[2];batch(geo,col,x,.08,z,spacing,maize?1.30:grass?.56:.75,spacing,[0,maize?0:rot,0],{kind:'cropLeaf'});}
}
for(let j=0;j<32;j++){let x=5+j*12+rand()*6,z=-26-rand()*27;shadeTree(x,z,10+rand()*8,3.4+rand()*2.1,[0x5d824f,0x51794b,0x638b59][j%3]);}
for(let j=0;j<95;j++){
 let x=-200+j*9.0+rand()*15,z=-170-rand()*65;shadeTree(x,z,12+rand()*15,4.5+rand()*3.4,0x5b8754);}
for(let j=0;j<50;j++){let x=490+rand()*100,z=-140+j*10+rand()*12;shadeTree(x,z,13+rand()*10,4.2+rand()*2.8,0x5b8754);}
// Low garden groundcover; exact shrub assets are streamed in the detailed view.
if(software){for(let i=0;i<65;i++){let x=111.1+rand()*1.4,z=35+rand()*12;batch(leafGeo,0xffffff,x,.34,z,.60,.55,.60,[0,rand()*6.28,0],leafOpts);}}
for(let k=0;k<15;k++){let x=114.1+k*.36;if(software&&x<117.8)batch(veg,0x387d39,x,.34,46.15,.68,.72,.68,[0,k*2.399,0],{side:THREE.DoubleSide});}
if(!useV5){for(let k=0;k<25;k++){let x=114.15+Math.sin(k*6.14)**2*.19,z=41.15+k*.18;flowerSites.push({x,z,k:.82,variant:k%3,r:k*2.399});}
for(let k=0;k<21;k++){flowerSites.push({x:114.2+k*.23,z:46.12,k:.76,variant:k%3,r:k*2.399});}}
flush();
function instanceAsset(root,positions,group=''){
 root.updateMatrixWorld(true);
 const meshes=[];root.traverse(o=>{if(o.isMesh)meshes.push(o)});
 const base=new THREE.Matrix4(),qtemp=new THREE.Quaternion(),vtemp=new THREE.Vector3(),st=new THREE.Vector3(),qrot=new THREE.Quaternion();
 for(const o of meshes){
  const n=o.isInstancedMesh?o.count:1,out=new THREE.InstancedMesh(o.geometry,o.material,positions.length*n);out.frustumCulled=true;out.castShadow=true;out.receiveShadow=true;
  let i=0;
  for(const site of positions){base.compose(vtemp.set(X(site.x),site.h||0.04,Z(site.z)),qrot.setFromAxisAngle(new THREE.Vector3(0,1,0),site.rot||0),st.setScalar(site.scale||1));
   for(let j=0;j<n;j++){let M=o.matrixWorld.clone();if(o.isInstancedMesh){let local=new THREE.Matrix4();o.getMatrixAt(j,local);M.multiply(local)}out.setMatrixAt(i++,base.clone().multiply(M));}
  }
  out.instanceMatrix.needsUpdate=true;out.computeBoundingSphere();out.userData.upgradeGroup=group;scene.add(out);
 }
}
if(useV5){
 for(const name of ['home','greenhouse','farm']){let model=detailModels[name];model.position.set(X(129),0,Z(35));model.traverse(o=>{if(o.isMesh){o.castShadow=true;o.receiveShadow=true;}});scene.add(model);}
 for(const type of ['cow','sheep','duck','hen','goose','turkey'])instanceAsset(detailModels[type],animalSites.filter(p=>p.type===type));
 for(const type of ['banana','bamboo','palm'])for(const spec of new Set(specialSites.filter(p=>p.type===type).map(p=>p.species)))instanceAsset(detailModels[type],specialSites.filter(p=>p.species===spec),spec);
 instanceAsset(detailModels.tractor,[{x:337,z:46.5,rot:1.1}],'tractor');
 renderer.shadowMap.needsUpdate=true;
}
// Lightweight material pass: preserve albedo, alpha and color, avoid extra
// physical transmission, reflection and double-sided transparent render passes.
if(fast&&!software){
 const cheap=new Map();
 const convert=m=>{if(!m||m===groundMat)return m;
   if(cheap.has(m))return cheap.get(m);
   const props={color:m.color?.clone()??0xffffff,map:m.map??null,alphaMap:m.alphaMap??null,
     alphaTest:m.alphaTest??0,side:m.side,transparent:m.transparent,opacity:m.opacity,depthWrite:m.depthWrite,vertexColors:m.vertexColors};
   const q=m.userData.treeProxy?new THREE.MeshBasicMaterial(props):new THREE.MeshLambertMaterial({...props,emissive:m.emissive?.clone()??0x000000,emissiveIntensity:m.emissiveIntensity??0});
   q.userData={...m.userData};q.name=m.name;q.forceSinglePass=true;cheap.set(m,q);return q;
 };
 scene.traverse(o=>{if(o.isMesh)o.material=Array.isArray(o.material)?o.material.map(convert):convert(o.material)});
}
const upgradeState=useV5&&!fast?installUpgrades({scene,detailModels,renderer,plan,specialSites,upgradeSites,mobile}):null;
// Near crop geometry is streamed independently of the thousands of distant visual cells.
// All plant placements remain in the Rev07 cultivable-cell raster; mobile experiences the same model with less distant geometry.
let cropLOD=null;
if(nativeLOD){
 let groups=[];scene.traverse(o=>{if(o.isInstancedMesh){const id=lowCrop.indexOf(o.geometry);if(id>=0)groups.push({id,o})}});
 const nil=new THREE.Matrix4().makeScale(0,0,0),limit=fast?30:mobile?300:650;
 for(const g of groups){g.original=[];g.coords=[];g.key='';for(let i=0;i<g.o.count;i++){let m=new THREE.Matrix4();g.o.getMatrixAt(i,m);g.original.push(m);g.coords.push(new THREE.Vector3().setFromMatrixPosition(m));}
  g.high=new THREE.InstancedMesh([cropGrass,cropMaize,cropBroad][g.id],g.o.material,limit);g.high.count=0;g.high.frustumCulled=false;g.high.castShadow=!mobile;g.high.receiveShadow=true;scene.add(g.high);
  if(useV5&&!fast&&g.id===1){g.real=[];let root=detailModels.corn;root.updateMatrixWorld(true);root.traverse(o=>{if(o.isMesh&&!o.isInstancedMesh){let m=new THREE.InstancedMesh(o.geometry,o.material,limit*2);m.count=0;m.frustumCulled=false;m.castShadow=!mobile;m.receiveShadow=true;scene.add(m);g.real.push({m,base:o.matrixWorld.clone()})}});if(g.real.length)g.high.visible=false;else g.real=null;}

 }
 let last=0;
 cropLOD={update(now){if(now-last<650)return;last=now;for(const g of groups){let near=[];for(let i=0;i<g.coords.length;i++){let d=g.coords[i].distanceToSquared(camera.position);if(d<(fast?18:mobile?30:48)**2)near.push({i,d})}near.sort((a,b)=>a.d-b.d);near=near.slice(0,limit);let key=near.map(t=>t.i).join(',');if(key===g.key)continue;g.key=key;let selected=new Set(near.map(t=>t.i));for(let i=0;i<g.original.length;i++)g.o.setMatrixAt(i,selected.has(i)?nil:g.original[i]);g.o.instanceMatrix.needsUpdate=true;g.high.count=near.length;near.forEach((t,i)=>g.high.setMatrixAt(i,g.original[t.i]));g.high.instanceMatrix.needsUpdate=true;
 if(g.real){for(const {m,base} of g.real){let a=0;for(const t of near){const v=g.coords[t.i];for(let r=0;r<2;r++){const M=new THREE.Matrix4().makeTranslation(v.x+(r-.5)*.58,.06,v.z+(r-.5)*.30).multiply(new THREE.Matrix4().makeRotationY((t.i%7)*.12)).multiply(base);m.setMatrixAt(a++,M)}}m.count=a;m.instanceMatrix.needsUpdate=true;}}
 renderer.shadowMap.needsUpdate=true;}}};
}
// Stream detailed 3D botanical geometry rather than drawing toy trees. Near trees use real UV-mapped mesh;
// distant trees use a ray-traced impostor to keep the full 10-hectare view usable on mobile.
let botanyState=null,botanyPromise=null;
async function packed(name,capacity){
 const [desc,buf]=await Promise.all([fetch('models/'+name+'.json?v=5').then(r=>r.json()),fetch('models/'+name+'.bin?v=5').then(r=>r.arrayBuffer())]);
 return desc.map(d=>{const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.BufferAttribute(new Float32Array(buf,d.pos,d.verts*3),3));g.setAttribute('normal',new THREE.BufferAttribute(new Float32Array(buf,d.normal,d.verts*3),3));g.setAttribute('uv',new THREE.BufferAttribute(new Float32Array(buf,d.uv,d.verts*2),2));g.setIndex(new THREE.BufferAttribute(new Uint32Array(buf,d.index,d.indices),1));g.computeBoundingSphere();
 const tm=trackedLoad(loader,'models/'+d.textures[0]+'?v=5',()=>renderer.shadowMap.needsUpdate=true);tm.colorSpace=THREE.SRGBColorSpace;tm.flipY=false;tm.wrapS=tm.wrapT=THREE.RepeatWrapping;tm.anisotropy=4;
 const nm=d.textures[1]?trackedLoad(loader,'models/'+d.textures[1]+'?v=5',()=>renderer.shadowMap.needsUpdate=true):null;if(nm){nm.flipY=false;nm.wrapS=nm.wrapT=THREE.RepeatWrapping;}
 const m=new THREE.MeshStandardMaterial({map:tm,normalMap:nm,normalScale:new THREE.Vector2(.38,.38),side:THREE.DoubleSide,roughness:.83,color:d.textures[0].includes('_leaves_')?0xc3eab8:0xffffff,alphaTest:d.textures[0].endsWith('.png')?.40:0});if(d.textures[0].includes('_leaves_')){m.color.setHex(0xd5e6d0);m.emissive.setHex(0x345326);m.emissiveMap=tm;m.emissiveIntensity=.18;}const o=new THREE.InstancedMesh(g,m,capacity);o.count=0;o.castShadow=true;o.receiveShadow=true;o.frustumCulled=false;scene.add(o);return o});
}
if(!software&&!fast){botanyPromise=Promise.all([packed('tree',mobile?6:12),packed('tree2',mobile?6:12),packed('turf',mobile?380:900),packed('fern',90),packed('flower',mobile?80:150),packed('flower2',mobile?80:150),packed('flower3',mobile?80:150),packed('shrub',170)]).then(async ([a,b,turf,fern,flowers,flowers2,flowers3,shrubs])=>{
 const proxies=[null,null];scene.traverse(o=>{if(o.isInstancedMesh&&o.material.userData.treeProxy&&!o.userData.upgradeGroup){proxies[o.material.userData.variant]=o;o.frustumCulled=false}});
 const pastureRects=[[137,200,15,27],[153,200,15,27],[187,197,12,30],[200,197,13,30],[267,146,12,17],[280,146,13,17],[242,196,11,12],[285,199,30,26],[325,198,25,27]];const pastureSites=[];for(const [x,z,w,d] of pastureRects)for(let xx=x+.4;xx<x+w-.3;xx+=.72)for(let zz=z+.4;zz<z+d-.3;zz+=.72){let a=Math.sin(xx*31.27+zz*21.3)*.24,b=Math.cos(xx*26.71+zz*18.3)*.24;pastureSites.push([xx+a,zz+b,(xx*2.13+zz*1.23)%6.28]);} const pastureTurf=turf.map(o=>{const m=new THREE.InstancedMesh(o.geometry,o.material,mobile?650:1500);m.count=0;m.frustumCulled=false;m.castShadow=false;m.receiveShadow=true;scene.add(m);return m;});
 const sites=[treeSites.filter(t=>!t.variant),treeSites.filter(t=>t.variant)];const original=proxies.map(p=>{const arr=[];if(p)for(let i=0;i<p.count;i++){let m=new THREE.Matrix4();p.getMatrixAt(i,m);arr.push(m)}return arr;});
 const zero=new THREE.Matrix4().makeScale(0,0,0);
 await Promise.allSettled(baseLoads);
 const aerial=[bakeTopCanopy(renderer,a,sites[0]),bakeTopCanopy(renderer,b,sites[1])];for(const t of aerial)if(t)scene.add(t.mesh);
 let oldKey='',last=0;
 botanyState={update(now){if(now-last<350)return;last=now;let keys=[],chosen=[];for(let v=0;v<2;v++){let nearest=sites[v].map((p,i)=>({p,i,d:camera.position.distanceTo(new THREE.Vector3(X(p.x),p.h*.4,Z(p.z)))})).filter(o=>o.d<(mobile?53:80)).sort((a,b)=>a.d-b.d).slice(0,mobile?6:12);chosen.push(nearest);keys.push(nearest.map(o=>o.i).join(','));}
 const nearFlowers=flowerSites.map((p,i)=>({p,i,d:camera.position.distanceTo(new THREE.Vector3(X(p.x),0,Z(p.z)))})).filter(o=>o.d<70).sort((a,b)=>a.d-b.d).slice(0,mobile?150:370);const nearPasture=useV5?pastureSites.map((p,i)=>({p,i,d:camera.position.distanceToSquared(new THREE.Vector3(X(p[0]),0,Z(p[1])))})).filter(o=>o.d<900).sort((a,b)=>a.d-b.d).slice(0,mobile?650:1500):[];let overhead=camera.position.y>35&&camera.position.y/Math.max(1,camera.position.distanceTo(controls.target))>.24;let key=overhead+':'+keys.join('|')+':'+nearPasture.map(o=>o.i).join(',')+':'+(camera.position.distanceTo(new THREE.Vector3(X(126),3,Z(42)))<72)+':'+nearFlowers.map(o=>o.i).join(',');
 if(key===oldKey)return;oldKey=key;
 [a,b].forEach((parts,v)=>{let proxy=proxies[v],near=chosen[v],sel=new Set(near.map(o=>o.i));if(proxy){for(let i=0;i<proxy.count;i++)proxy.setMatrixAt(i,sel.has(i)?zero:original[v][i]);proxy.instanceMatrix.needsUpdate=true;}
 if(aerial[v]){const t=aerial[v];t.mesh.visible=overhead;for(let i=0;i<t.matrices.length;i++)t.mesh.setMatrixAt(i,sel.has(i)?zero:t.matrices[i]);t.mesh.instanceMatrix.needsUpdate=true;}
 for(let o of parts){o.count=near.length;near.forEach(({p},i)=>{tmp.position.set(X(p.x),.05,Z(p.z));tmp.rotation.set(0,p.rot,0);const sc=p.crown*2/(v?1.2542:.9458);tmp.scale.set(sc,p.h,sc);tmp.updateMatrix();o.setMatrixAt(i,tmp.matrix)});o.instanceMatrix.needsUpdate=true;}
 });
 let nearHome=camera.position.distanceTo(new THREE.Vector3(X(126),3,Z(42)))<72;
 turf.forEach(o=>{o.visible=false;if(o.count===0){let n=0;for(let k=0;k<3000&&n<(mobile?380:900);k++){let x=105+rand()*45,z=18+rand()*48;
 if((x>121&&x<138&&z>25&&z<45)||(x>113.5&&x<126.6&&z>34.4&&z<48.5&&!(x>114.5&&x<118.1&&z>41.1&&z<45.8))||(x>129&&x<143&&z>49&&z<65)||(x>117.7&&x<122.5&&z>47&&z<54))continue;
 tmp.position.set(X(x),.065,Z(z));tmp.rotation.set(0,rand()*6.28,0);tmp.scale.set(1,1.2,1);tmp.updateMatrix();o.setMatrixAt(n++,tmp.matrix);}o.count=n;o.instanceMatrix.needsUpdate=true;}});
 pastureTurf.forEach(o=>{o.count=nearPasture.length;nearPasture.forEach(({p},i)=>{tmp.position.set(X(p[0]),.07,Z(p[1]));tmp.rotation.set(0,p[2],0);tmp.scale.set(1.45,.58+(i%7)*.06,1.45);tmp.updateMatrix();o.setMatrixAt(i,tmp.matrix)});o.instanceMatrix.needsUpdate=true;});
 fern.forEach(o=>{o.visible=nearHome;if(!o.count){let n=0;for(let i=0;i<56;i++){let scale=.28+rand()*.34;tmp.position.set(X(112.3+rand()*.7),.16,Z(35+rand()*12));tmp.rotation.set(0,rand()*6.28,0);tmp.scale.set(scale,scale,scale);tmp.updateMatrix();o.setMatrixAt(n++,tmp.matrix);}o.count=n;o.instanceMatrix.needsUpdate=true;}});
 [flowers,flowers2,flowers3].forEach((parts,v)=>parts.forEach(o=>{const fs=nearFlowers.filter(f=>f.p.variant===v).slice(0,mobile?80:150);o.count=fs.length;fs.forEach(({p},i)=>{tmp.position.set(X(p.x),.09,Z(p.z));tmp.rotation.set(0,p.r,0);tmp.scale.setScalar(p.k);tmp.updateMatrix();o.setMatrixAt(i,tmp.matrix);});o.instanceMatrix.needsUpdate=true;}));
 shrubs.forEach(o=>{o.visible=nearHome;if(!o.count){for(let i=0;i<170;i++){let x=i<120?111.2+Math.sin(i*13.7)**2*1.65:114.1+(i-120)*.105,z=i<120?34.2+i*.108:46.11;tmp.position.set(X(x),i<120?.11:.26,Z(z));tmp.rotation.set(0,i*2.399,0);tmp.scale.setScalar(i<120?.78+(i%5)*.14:.52+(i%4)*.09);tmp.updateMatrix();o.setMatrixAt(i,tmp.matrix)}o.count=170;o.instanceMatrix.needsUpdate=true;}});
 renderer.shadowMap.needsUpdate=true;
 }};
 botanyState.update(performance.now()+1000);document.querySelector('.small').textContent='ESTATE VISUAL · V5+ · MODEL DETAIL';
 }).catch(e=>console.warn('Detail botanical models unavailable:',e));
 for(const name of ['sofa','armchair','coffee','outdoor','potted']){const sites=furnitureSites.filter(f=>f[0]===name);packed(name,sites.length).then(parts=>{for(let o of parts){o.count=sites.length;sites.forEach((f,i)=>{tmp.position.set(X(f[1]),f[3],Z(f[2]));tmp.rotation.set(0,f[5],0);tmp.scale.setScalar(f[4]);tmp.updateMatrix();o.setMatrixAt(i,tmp.matrix)});o.instanceMatrix.needsUpdate=true;}renderer.shadowMap.needsUpdate=true;}).catch(e=>console.warn(name,e))}
}
const views={
 estate:{t:[200,0,125],p:[560,395,460],title:'Seluruh estate',text:'400 × 250 m · 10 hektar. Denah Rev07 dengan tanah tanam 6,3173 ha dan 171 titik tanaman/sarang.'},
 top:{t:[215,0,125],p:[215,650,126],title:'Denah dari atas',text:'Lahan, zona pakan, enam kandang, jalan utama dan sungai lurus 20 m.'},
 house:{t:[128.7,2.35,35.7],p:[111.9,1.8,50.8],title:'Rumah privat',text:'Bangunan L 207 m², dek, area rooftop, garasi 12 × 8 m dan sabuk buah/kelulut.'},
 livestock:{t:[242,1,199],p:[310,100,290],title:'Peternakan',text:'10 sapi, 24 domba, 100 ayam, 50 itik, 20 angsa dan 2 kalkun; zona terpisah.'},
 feed:{t:[200,1,147],p:[242,52,182],title:'Feed bank',text:'1.500 m²: lumbung, hay, penyimpanan silase modular, penerimaan dan loading.'},
 energy:{t:[335,1,62],p:[395,80,121],title:'Solar & unit pakan',text:'1.500 m² agrivoltaik; panel ditinggikan. Feed mill, workshop, BSF dan kultur azolla di utara.'},
 garden:{t:[94.5,2.12,88],p:[113.2,1.85,103],title:'Kebun & agroforestri',text:'Tanaman sela di antara pohon, greenhouse, buah naga, apiari, bambu dan tanaman pangan.'},
 river:{t:[412,1,130],p:[472,90,220],title:'Parit dan sungai',text:'Sungai 20 m, bahu/batas, jalan 6 m, gerbang tunggal dan parit keliling 2 m. Sel ikan konseptual.'}
};
const labels=[
 [128,20,10,'Rumah','house'],[200,141,9,'Feed bank','feed'],[152,190,9,'Sapi','livestock'],[200,194,7,'Domba','livestock'],[280,146,5,'Ayam','livestock'],[248,199,5,'Kalkun','livestock'],[299,215,5,'Itik','livestock'],[338,215,5,'Angsa','livestock'],[340,32,9,'Workshop','energy'],[285,35,6,'Unit protein','energy'],[310,27,7,'Feed mill','energy'],[360,92,7,'Solar + rumput','energy'],[90,87,6,'Greenhouse','garden'],[62,36,5,'Apiari','garden'],[55,216,10,'Sagu','garden'],[437,110,2,'Sungai 20 m','river']
].map(([x,z,y,n,view],i)=>{const el=document.createElement('button');el.className='label'+([4,5,6,7,10,14,15].includes(i)?' minor':'');el.textContent=n;el.addEventListener('click',()=>select(view));$('labels').appendChild(el);return {el,pos:new THREE.Vector3(X(x),y,Z(z)),view,n}});
let current='estate',motion=null,showLabels=true;
function setView(key,animate=true){fastDirty=true;const a=views[key];if(!a)return;current=key;const to=new THREE.Vector3(X(a.t[0]),a.t[1],Z(a.t[2]));const cp=new THREE.Vector3(X(a.p[0]),a.p[1],Z(a.p[2]));if(animate)motion={s:performance.now(),from:camera.position.clone(),tf:controls.target.clone(),to:cp,tt:to};else{camera.position.copy(cp);controls.target.copy(to);controls.update()}
 $('infoTitle').textContent=a.title;$('infoText').textContent=a.text;document.querySelectorAll('[data-view]').forEach(b=>b.classList.toggle('active',b.dataset.view===key));
}
function select(k){setView(k,true)}
$('dock').addEventListener('click',e=>{if(e.target.dataset.view)select(e.target.dataset.view)});
$('labelToggle').onclick=()=>{showLabels=!showLabels;$('labelToggle').setAttribute('aria-pressed',showLabels);$('labels').classList.toggle('hide',!showLabels)};
$('shadowToggle').onclick=()=>{fastDirty=true;renderer.shadowMap.enabled=!renderer.shadowMap.enabled;renderer.shadowMap.needsUpdate=true;$('shadowToggle').setAttribute('aria-pressed',renderer.shadowMap.enabled);scene.traverse(o=>{if(o.material)o.material.needsUpdate=true})};
$('mapBtn').onclick=()=>$('mapmodal').classList.remove('hide');$('closeMap').onclick=()=>$('mapmodal').classList.add('hide');$('mapmodal').addEventListener('click',e=>{if(e.target===$('mapmodal'))$('mapmodal').classList.add('hide')});
$('photoBtn').onclick=()=>{let k=current==='top'?'estate':current;$('photoImage').src='render-'+k+'.jpg?v=5';$('photoImage').alt='Render arsip V5 '+k+' (sebelum upgrade)';document.querySelectorAll('[data-photo]').forEach(b=>b.classList.toggle('active',b.dataset.photo===k));$('photomodal').classList.remove('hide');};$('closePhoto').onclick=()=>$('photomodal').classList.add('hide');function photoZoom(){const f=$('photoFrame'),active=f.classList.toggle('zoomed');$('zoomPhoto').textContent=active?'Kecilkan':'Perbesar detail';if(!active){f.scrollLeft=0;f.scrollTop=0;}}$('zoomPhoto').onclick=photoZoom;$('photoImage').onclick=photoZoom;$('photomodal').addEventListener('click',e=>{const k=e.target.dataset.photo;if(k){$('photoFrame').classList.remove('zoomed');$('zoomPhoto').textContent='Perbesar detail';$('photoImage').src='render-'+k+'.jpg?v=5';$('photoImage').alt='Render arsip V5 '+k+' (sebelum upgrade)';document.querySelectorAll('[data-photo]').forEach(b=>b.classList.toggle('active',b.dataset.photo===k))}});
controls.addEventListener('start',()=>motion=null);
function resize(){fastDirty=true;camera.aspect=innerWidth/innerHeight;camera.fov=fovFor();camera.updateProjectionMatrix();renderer.setSize(innerWidth,innerHeight)}window.addEventListener('resize',resize);
setView('estate',false);if(mobile){camera.position.multiplyScalar(1.12);controls.update()}
if(!software){await Promise.race([Promise.allSettled(baseLoads),new Promise(r=>setTimeout(r,fast?2200:16000))]);if(botanyPromise)await Promise.race([botanyPromise,new Promise(r=>setTimeout(r,10000))]);}
$('loading').classList.add('hide');if(software){$('infoText').textContent+=' Mode 3D kompatibilitas (tanpa GPU) hanya peta skematis. Render foto diambil dari model arsitektur detail.';document.querySelector('.small').textContent='ESTATE VISUAL · REV07 · 3D SEDERHANA';$('photoBtn').onclick();$('photoImage').src='render-house.jpg?v=5';$('photoImage').alt='Render Cycles rumah dari model 3D Rev07';document.querySelectorAll('[data-photo]').forEach(b=>b.classList.toggle('active',b.dataset.photo==='house'));}else{$('shadowToggle').setAttribute('aria-pressed',String(renderer.shadowMap.enabled));if(fast){document.querySelector('.small').textContent='ESTATE VISUAL · PREVIEW RINGAN';}if(!useV5){$('infoText').textContent+=' Model detail belum termuat; sedang memakai model skematis.';$('photoBtn').onclick();}}
// Aerial navigation needs the land-use map and architecture silhouettes, not
// subpixel geometry. Keep exact animal positions as point impostors and restore
// the same detailed instances automatically when descending into a zone.
const previewCullers=[];
let overviewPoints=null,lastOverview=null;
if(fast&&!software){
 scene.updateMatrixWorld(true);
 const unit=new THREE.Matrix4();
 scene.traverse(o=>{
  if(!o.isInstancedMesh||o.count<12||!o.geometry?.attributes?.position)return;
  o.geometry.computeBoundingSphere();
  o.getMatrixAt(0,unit);
  const r=o.geometry.boundingSphere.radius*o.matrixWorld.getMaxScaleOnAxis()*unit.getMaxScaleOnAxis();
  if(Number.isFinite(r)&&r<1.8)previewCullers.push({o,visible:o.visible});
 });
 const pos=[],colors=[],color=new THREE.Color();
 for(const a of animalSites){pos.push(X(a.x),.35,Z(a.z));color.set(a.type==='cow'?0xd7d5c5:a.type==='sheep'?0xf0e9d2:a.type==='hen'?0xb99666:0xe5dfcc);colors.push(color.r,color.g,color.b)}
 const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.Float32BufferAttribute(pos,3));g.setAttribute('color',new THREE.Float32BufferAttribute(colors,3));
 overviewPoints=new THREE.Points(g,new THREE.PointsMaterial({vertexColors:true,size:1.15,sizeAttenuation:true,transparent:true,opacity:.88,depthWrite:false}));
 overviewPoints.visible=false;scene.add(overviewPoints);
}
function updatePreviewLOD(){
 if(!fast||!overviewPoints)return;
 const wide=camera.position.y>135&&camera.position.distanceTo(controls.target)>160;
 if(wide===lastOverview)return;
 lastOverview=wide;overviewPoints.visible=wide;
 for(const c of previewCullers)c.o.visible=wide?false:c.visible;
}
const proj=new THREE.Vector3(),dir=new THREE.Vector3();let lastShadowAt=0,shadowKey='';
function refineSun(now){if(software||!renderer.shadowMap.enabled||now-lastShadowAt<380)return;lastShadowAt=now;
 const distance=camera.position.distanceTo(controls.target),radius=Math.max(35,Math.min(395,Math.ceil(distance*.83/15)*15));const cx=Math.round(controls.target.x/8)*8,cz=Math.round(controls.target.z/8)*8,key=cx+','+cz+','+radius;
 if(key===shadowKey)return;shadowKey=key;sun.target.position.set(cx,0,cz);sun.position.set(cx-220,272,cz-195);
 sun.shadow.camera.left=-radius;sun.shadow.camera.right=radius;sun.shadow.camera.top=radius;sun.shadow.camera.bottom=-radius;sun.shadow.camera.updateProjectionMatrix();sun.shadow.normalBias=radius<100?.015:.055;renderer.shadowMap.needsUpdate=true;
}
const manualQA=query.has('manual');
if(typeof document!=='undefined' && typeof location!=='undefined'){
 const qualityButton=$('qualityBtn');if(qualityButton){qualityButton.textContent=fast?'Detail penuh':'Preview ringan';qualityButton.onclick=()=>{const q=new URL(location.href);if(fast)q.searchParams.set('quality','high');else{q.searchParams.delete('quality');q.searchParams.delete('manual');}location.href=q.href;};}
}
let lastDrawAt=-10000, lastTick=-10000;controls.addEventListener('change',()=>{fastDirty=true;});
function render(now){
 if(!manualQA)requestAnimationFrame(render);
 if(fast&&now-lastTick<40)return;lastTick=now;
 if(motion){const a=Math.min(1,(now-motion.s)/850),t=1-Math.pow(1-a,3);camera.position.lerpVectors(motion.from,motion.to,t);controls.target.lerpVectors(motion.tf,motion.tt,t);if(a>=1)motion=null}
 controls.update();if(fast&&!motion&&!fastDirty&&now-lastDrawAt<1000)return;
 fastDirty=false;lastDrawAt=now;updatePreviewLOD();if(lawnDetail)lawnDetail.update(now,camera.position);if(upgradeState)upgradeState.update(now,camera.position,controls.target);refineSun(now);if(botanyState)botanyState.update(now);if(cropLOD)cropLOD.update(now);if(!fast&&!software&&waterMat.normalMap){waterMat.normalMap.offset.set(now*.000016,now*.000009);riverMat.normalMap.offset.set(now*.000012,now*.000007);}renderer.render(scene,camera);
 if(showLabels){for(const l of labels){proj.copy(l.pos).project(camera);const near=controls.target.distanceTo(l.pos)<(current==='estate'||current==='top'?600:145);const visible=near&&proj.z<1&&proj.z>-1&&Math.abs(proj.x)<1.0&&Math.abs(proj.y)<.95;l.el.style.display=visible?'block':'none';if(visible){l.el.style.left=(proj.x*.5+.5)*innerWidth+'px';l.el.style.top=(-proj.y*.5+.5)*innerHeight+'px'}}}
 camera.getWorldDirection(dir);const az=Math.atan2(dir.x,-dir.z);$('north').style.transform='rotate('+(-az*180/Math.PI)+'deg)';
}
if(!manualQA)requestAnimationFrame(render);window.estate={scene,camera,controls,select,plan,renderer,software,quality:fast?'preview':'high',revision:THREE.REVISION,upgradeState,lawnDetail,renderFrame:()=>render(performance.now()),setView:(key)=>setView(key,false)};
