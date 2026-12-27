import {performance} from 'node:perf_hooks';
const els=new Map();const noop=()=>{};
const ctx=new Proxy({createLinearGradient:()=>({addColorStop:noop}),createRadialGradient:()=>({addColorStop:noop}),measureText:()=>({width:25})},{get:(o,k)=>k in o?o[k]:noop});
class E{
 constructor(name='div'){this.nodeName=name.toUpperCase();this.style={};this.dataset={};this.attrs={};this.complete=true;this.width=1024;this.height=1024;this.clientHeight=800;this.clientWidth=1280;this.listeners={};this.classList={add:noop,remove:noop,toggle:noop};this.children=[]}
 addEventListener(k,f){this.listeners[k]=f} removeEventListener(){}
 setAttribute(k,v){this.attrs[k]=v} getAttribute(k){return this.attrs[k]}
 appendChild(e){this.children.push(e);return e} getRootNode(){return doc}
 getContext(k){return k==='2d'?ctx:null}
 getBoundingClientRect(){return {x:0,y:0,top:0,left:0,width:1280,height:800}}
 set src(s){this._src=s;if(this.listeners.load)setTimeout(()=>this.listeners.load.call(this),0)} get src(){return this._src}
}
const doc={createElement:n=>new E(n),createElementNS:(ns,n)=>new E(n),getElementById:n=>{if(!els.has(n))els.set(n,new E());return els.get(n)},querySelector:n=>doc.getElementById(n),querySelectorAll:()=>[],addEventListener:noop,removeEventListener:noop};
globalThis.window=globalThis;globalThis.document=doc;globalThis.innerWidth=1280;globalThis.innerHeight=800;globalThis.devicePixelRatio=1;globalThis.addEventListener=noop;let frame;globalThis.requestAnimationFrame=f=>{frame=f;return 1}
await import('./main.js');
if(!globalThis.estate||!estate.software)throw new Error('Fallback did not initialise');
const n=estate.scene.children.length;
frame(performance.now()+2000);
for(const k of ['house','livestock','feed','energy','garden','river','top','estate']){estate.select(k);frame(performance.now()+2000);if(!doc.getElementById('infoTitle').textContent)throw new Error(k)}
doc.getElementById('photoBtn').onclick();if(!doc.getElementById('photoImage').src.includes('render-estate.jpg'))throw new Error('Photo error');
doc.getElementById('labelToggle').onclick();doc.getElementById('mapBtn').onclick();doc.getElementById('closeMap').onclick();doc.getElementById('closePhoto').onclick();
console.log('Runtime smoke test passed: fallback scene',n,'children; all 8 camera presets and photo/label/map handlers executed (DOM stubs, not browser QA)');
