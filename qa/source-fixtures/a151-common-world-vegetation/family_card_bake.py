from pathlib import Path
import ctypes as C,json,struct,hashlib,math,io
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt
import argparse
p=argparse.ArgumentParser()
p.add_argument('--family',choices=['island_tree_01','island_tree_02'],required=True)
p.add_argument('--source-dir',type=Path,required=True)
p.add_argument('--out',type=Path,required=True)
p.add_argument('--mode',choices=['preflight','bake'],default='preflight')
args=p.parse_args()
FAMILY=args.family
ROOT=args.out.resolve();SOURCE=args.source_dir.resolve()
manifest=json.loads((Path(__file__).resolve().parent/'family-source-manifest.json').read_text())
fam=manifest['families'][FAMILY]
assert SOURCE.is_dir() and ROOT!=SOURCE and SOURCE not in ROOT.parents
def verify_pin(name):
 assert Path(name).name==name
 f=SOURCE/name;assert f.is_file() and not f.is_symlink(),f
 b=f.read_bytes();pin=manifest['source_pins'][name]
 assert len(b)==pin['bytes'] and hashlib.sha256(b).hexdigest()==pin['sha256'] and hashlib.sha1(('blob %d'%len(b)).encode()+b'\x00'+b).hexdigest()==pin['git_blob_sha'],name
 return pin
source_pins={fam['source_model']:verify_pin(fam['source_model'])}
raw=(SOURCE/fam['source_model']).read_bytes()
size=struct.unpack_from('<I',raw,12)[0];j=json.loads(raw[20:20+size])
assert len(j['nodes'])==1 and j['nodes'][0]['mesh']==0 and not any(k in j['nodes'][0] for k in ['scale','rotation','translation','matrix'])
for im in j['images']:
 assert 'uri' in im and im['uri'].startswith('a26-shared-')
 source_pins[im['uri']]=verify_pin(im['uri'])
for view in range(4):
 name=f'{FAMILY}-card-{view}.png';source_pins[name]=verify_pin(name)
 assert Image.open(SOURCE/name).size==(1024,1024)
assert [m['name'] for m in j['materials']]==fam['expected_material_names']
semantic=[]
def uv_transform(t):
 assert t.get('texCoord',0)==0
 ext=t.get('extensions',{}).get('KHR_texture_transform',{})
 assert ext.get('rotation',0)==0 and ext.get('texCoord',0)==0
 return (ext.get('scale',[1.,1.]),ext.get('offset',[0.,0.]))
for i,m in enumerate(j['materials']):
 mr=m['pbrMetallicRoughness'];base=mr['baseColorTexture'];normal=m['normalTexture'];rough=mr['metallicRoughnessTexture']
 assert mr.get('metallicFactor',1.)==0. and mr.get('roughnessFactor',1.)==1. and mr.get('baseColorFactor',[1.,1.,1.,1.])==[1.,1.,1.,1.]
 assert uv_transform(base)==uv_transform(normal)==uv_transform(rough)
 assert not m.get('emissiveTexture') and all(v==0 for v in m.get('emissiveFactor',[0,0,0]))
 assert not m.get('occlusionTexture'), 'Source declares AO; current lossless class map schema lacks independent AO channel. HOLD instead of inventing AO.'
 assert m.get('doubleSided',False), 'Original source winding/double-side gate'
 if i==1:assert m.get('alphaMode')=='MASK' and abs(m.get('alphaCutoff',.5)-.34)<.00001
 else:assert m.get('alphaMode','OPAQUE')=='OPAQUE'
 ext=m.get('extensions',{});assert set(ext)<=set(['KHR_materials_ior','KHR_materials_specular'])
 ior=float(ext.get('KHR_materials_ior',{}).get('ior',1.5))
 sp=ext.get('KHR_materials_specular',{});assert not sp.get('specularTexture') and not sp.get('specularColorTexture') and sp.get('specularColorFactor',[1.,1.,1.])==[1.,1.,1.]
 factor=float(sp.get('specularFactor',1.));f0=((ior-1)/(ior+1))**2*factor
 def tex_name(t):return j['images'][j['textures'][t['index']]['source']]['uri']
 semantic.append({'slot':i,'source_material':m['name'],'family':FAMILY,'role':fam['semantic_roles'][i],'world_rule':'world_light_v1','material_rule':fam['rule_ids'][i],'base_srgb':tex_name(base),'normal_linear':tex_name(normal),'rough_linear_g':tex_name(rough),'source_ao':'absent_default_1','source_ior':ior,'source_f0':f0,'source_normal_scale':normal.get('scale',1.),'source_alpha_mode':m.get('alphaMode','OPAQUE'),'source_alpha_cutoff':m.get('alphaCutoff',.5),'source_uv_transform':uv_transform(base),'source_backlight':'not_declared_in_GLTF_shared_policy_required'})
ROOT.mkdir(parents=True,exist_ok=True)
preflight={'family':FAMILY,'source_pins':source_pins,'semantic_materials':semantic,'camera_metrics':fam['card_metrics'],'source_anchor':fam['source_anchor'],'source_height':fam['source_height'],'ortho_size':fam['ortho_size'],'rule_ids':['world_light_v1','foliage_v1','bark_v1'],'scope':'source generator only; world/near policy acceptance pending','source_ao_rule':'missing_default_1; declared_data_requires_new_recipe'}
(ROOT/'family-source-preflight.json').write_text(json.dumps(preflight,indent=2)+'\n')
print('FAMILY_SOURCE_PREFLIGHT_PASS',FAMILY,len(source_pins),flush=True)
if args.mode=='preflight':raise SystemExit(0)
W=H=2048;P=C.c_void_p;I=C.c_int;U=C.c_uint;F=C.c_float
E=C.CDLL('libEGL.so.1');G=C.CDLL('libGLESv2.so.2')
def func(lib,name,ret,args):
 f=getattr(lib,name);f.restype=ret;f.argtypes=args;return f
egl=lambda n,r,a:func(E,n,r,a);gl=lambda n,r,a:func(G,n,r,a)
display=egl('eglGetPlatformDisplay',P,[U,P,P])(0x31DD,None,None)
a,b=I(),I();assert egl('eglInitialize',U,[P,C.POINTER(I),C.POINTER(I)])(display,C.byref(a),C.byref(b))
assert egl('eglBindAPI',U,[U])(0x30A0)
attrs=(I*15)(0x3033,1,0x3040,0x40,0x3024,8,0x3023,8,0x3022,8,0x3021,8,0x3025,24,0x3038)
conf=P();num=I();assert egl('eglChooseConfig',U,[P,P,C.POINTER(P),I,C.POINTER(I)])(display,attrs,C.byref(conf),1,C.byref(num)) and num.value
surf=egl('eglCreatePbufferSurface',P,[P,P,P])(display,conf,(I*5)(0x3057,W,0x3056,H,0x3038))
ctx=egl('eglCreateContext',P,[P,P,P,P])(display,conf,None,(I*3)(0x3098,3,0x3038))
assert surf and ctx and egl('eglMakeCurrent',U,[P,P,P,P])(display,surf,surf,ctx)
gs=gl('glGetString',C.c_char_p,[U]);print('renderer',gs(0x1F01),'version',gs(0x1F02),flush=True)
def shader(ty,s):
 k=gl('glCreateShader',U,[U])(ty);v=C.c_char_p(s.encode());gl('glShaderSource',None,[U,I,C.POINTER(C.c_char_p),C.POINTER(I)])(k,1,C.byref(v),None);gl('glCompileShader',None,[U])(k);ok=I();gl('glGetShaderiv',None,[U,U,C.POINTER(I)])(k,0x8B81,C.byref(ok))
 if not ok.value:
  buf=C.create_string_buffer(8192);gl('glGetShaderInfoLog',None,[U,I,C.POINTER(I),P])(k,8192,None,buf);raise RuntimeError(buf.value.decode())
 return k
vert="""#version 300 es
precision highp float;
layout(location=0) in vec3 pos;layout(location=1) in vec3 normal;layout(location=2) in vec2 uv0;
uniform mat4 VP;out vec3 wp;out vec3 wn;out vec2 uv;
void main(){wp=pos;wn=normal;uv=uv0;gl_Position=VP*vec4(pos,1.);}
"""
frag="""#version 300 es
precision highp float;
in vec3 wp;in vec3 wn;in vec2 uv;out vec4 frag;
uniform sampler2D base_tex,normal_tex,rough_tex;
uniform vec4 uv_transform;uniform float normal_scale;uniform int leaf,mode,material_id;
uniform vec3 eye;
vec3 encode_srgb(vec3 a){return mix(a*12.92,1.055*pow(max(a,vec3(0.)),vec3(1./2.4))-.055,step(vec3(.0031308),a));}
vec3 shade(vec3 a,vec3 N,vec3 V,float rough,float is_leaf,int mode){
 vec3 L=normalize(vec3(-.43,.80,.46));float amb=.37,beam=.9;
 if(mode==4){L=normalize(vec3(.25,.65,-.71));amb=.30;beam=.18;}
 if(mode==5){L=normalize(vec3(.67,.65,-.36));amb=.014;beam=.0015;}
 float nl=dot(N,L),nv=max(dot(N,V),.0001);
 vec3 H=normalize(V+L);float nh=max(dot(N,H),0.),vh=max(dot(V,H),0.);
 float aa=rough*rough,a2=aa*aa;float D=a2/(3.14159265*pow(nh*nh*(a2-1.)+1.,2.)+.00001);float k=(rough+1.)*(rough+1.)/8.;
 float G=nv/(nv*(1.-k)+k)*max(nl,0.)/(max(nl,0.)*(1.-k)+k+.00001);
 float F=.04+.96*pow(1.-vh,5.);float spec=D*G*F/max(4.*nv*max(nl,0.),.0001);
 vec3 back=vec3(.12,.20,.09)*is_leaf*max(-nl,0.);
 return clamp(a*amb+beam*(a*(max(nl,0.)*.96+back)+vec3(spec*max(nl,0.))),0.,1.);
}
void main(){
 vec2 u=uv*uv_transform.xy+uv_transform.zw;
 vec4 base=texture(base_tex,u);if(leaf==1&&base.a<.34)discard;
 vec3 N=normalize(wn);
 vec3 p1=dFdx(wp),p2=dFdy(wp);vec2 t1=dFdx(u),t2=dFdy(u);
 float det=t1.x*t2.y-t1.y*t2.x;
 if(abs(det)>1e-10){
 vec3 T=(p1*t2.y-p2*t1.y)/det;vec3 B=(-p1*t2.x+p2*t1.x)/det;
 T=T-N*dot(N,T);B=B-N*dot(N,B);
 if(length(T)>1e-8&&length(B)>1e-8){
 T=normalize(T);B=normalize(B);vec3 map=texture(normal_tex,u).xyz*2.-1.;
 map.xy*=normal_scale;N=normalize(mat3(T,B,N)*normalize(map));}
 }
 if(!gl_FrontFacing) N=-N;
 float rough=texture(rough_tex,u).g;
 if(mode==0)frag=vec4(encode_srgb(base.rgb),1.);
 else if(mode==1)frag=vec4(N*.5+.5,1.);
 else if(mode==2)frag=vec4(rough,float(leaf),0.,1.);
 else if(mode==6)frag=vec4(rough,float(leaf),float(material_id==2),1.);
 else frag=vec4(encode_srgb(shade(base.rgb,N,normalize(eye-wp),rough,float(leaf),mode)),1.);
}
"""
p=gl('glCreateProgram',U,[])()
for ty,s in [(0x8B31,vert),(0x8B30,frag)]:gl('glAttachShader',None,[U,U])(p,shader(ty,s))
gl('glLinkProgram',None,[U])(p);ok=I();gl('glGetProgramiv',None,[U,U,C.POINTER(I)])(p,0x8B82,C.byref(ok));assert ok.value
gen_buffers=gl('glGenBuffers',None,[I,C.POINTER(U)]);bind=gl('glBindBuffer',None,[U,U]);bd=gl('glBufferData',None,[U,C.c_ssize_t,P,U]);genvao=gl('glGenVertexArrays',None,[I,C.POINTER(U)]);bindvao=gl('glBindVertexArray',None,[U]);ena=gl('glEnableVertexAttribArray',None,[U]);attrib=gl('glVertexAttribPointer',None,[U,I,U,C.c_ubyte,I,P]);draw=gl('glDrawElements',None,[U,I,U,P])
def geometry(v,idx,mat):
 v=np.ascontiguousarray(v,dtype=np.float32);idx=np.ascontiguousarray(idx,dtype=np.uint32)
 vao=U();genvao(1,C.byref(vao));bindvao(vao)
 vbo,ibo=U(),U();gen_buffers(1,C.byref(vbo));bind(0x8892,vbo);bd(0x8892,v.nbytes,v.ctypes.data_as(P),0x88E4)
 gen_buffers(1,C.byref(ibo));bind(0x8893,ibo);bd(0x8893,idx.nbytes,idx.ctypes.data_as(P),0x88E4)
 for k,sz,off in [(0,3,0),(1,3,12),(2,2,24)]:ena(k);attrib(k,sz,0x1406,False,32,P(off))
 return vao.value,len(idx),mat
use=gl('glUseProgram',None,[U]);loc=gl('glGetUniformLocation',I,[U,C.c_char_p]);u1=gl('glUniform1f',None,[I,F]);u1i=gl('glUniform1i',None,[I,I]);u4=gl('glUniform4f',None,[I,F,F,F,F]);u3=gl('glUniform3f',None,[I,F,F,F]);um=gl('glUniformMatrix4fv',None,[I,I,C.c_ubyte,P])
gentex=gl('glGenTextures',None,[I,C.POINTER(U)]);btex=gl('glBindTexture',None,[U,U]);tpar=gl('glTexParameteri',None,[U,U,I]);texim=gl('glTexImage2D',None,[U,I,I,I,I,I,U,U,P]);mipmap=gl('glGenerateMipmap',None,[U]);pixel=gl('glPixelStorei',None,[U,I]);activate=gl('glActiveTexture',None,[U])
def tex(data,srgb):
 a=np.ascontiguousarray(np.asarray(Image.open(io.BytesIO(data)).convert('RGBA'),dtype=np.uint8))
 t=U();gentex(1,C.byref(t));btex(0x0DE1,t);pixel(0x0CF5,1);texim(0x0DE1,0,0x8C43 if srgb else 0x8058,a.shape[1],a.shape[0],0,0x1908,0x1401,a.ctypes.data_as(P));mipmap(0x0DE1)
 for k,val in [(0x2801,0x2703),(0x2800,0x2601),(0x2802,0x2901),(0x2803,0x2901)]:tpar(0x0DE1,k,val)
 assert gl('glGetError',U,[])()==0
 return t.value
def matrix(p,n,v):
 a=np.ascontiguousarray(v.T,dtype=np.float32);um(loc(p,n.encode()),1,False,a.ctypes.data_as(P))
viewport=gl('glViewport',None,[I,I,I,I]);clearcolor=gl('glClearColor',None,[F,F,F,F]);clear=gl('glClear',None,[U]);enable=gl('glEnable',None,[U]);front=gl('glFrontFace',None,[U]);read=gl('glReadPixels',None,[I,I,I,I,U,U,P]);err=gl('glGetError',U,[]);finish=gl('glFinish',None,[])
raw=(SOURCE/fam['source_model']).read_bytes();jl,tag=struct.unpack_from('<II',raw,12);j=json.loads(raw[20:20+jl]);bl,bt=struct.unpack_from('<II',raw,20+jl);data=raw[28+jl:28+jl+bl]
assert len(j['nodes'])==1 and j['nodes'][0]['mesh']==0 and not any(k in j['nodes'][0] for k in ['scale','rotation','translation','matrix'])
def acc(n):
 a=j['accessors'][n];b=j['bufferViews'][a['bufferView']];dtype=np.dtype({5126:'<f4',5125:'<u4',5123:'<u2'}[a['componentType']]);k={'VEC3':3,'SCALAR':1,'VEC2':2}[a['type']]
 return np.ndarray((a['count'],k),dtype=dtype,buffer=data,offset=b.get('byteOffset',0)+a.get('byteOffset',0),strides=(b.get('byteStride',k*dtype.itemsize),dtype.itemsize))
meshes=[];source_counts=[];anchor=np.array(fam['source_anchor']);h=fam['source_height'];extent=fam['ortho_size']
for m in j['meshes'][0]['primitives']:
 vs=acc(m['attributes']['POSITION'])-anchor;ns=acc(m['attributes']['NORMAL']);uv=acc(m['attributes']['TEXCOORD_0']);ix=acc(m['indices']).ravel();source_counts.append(len(ix)//3);meshes.append(geometry(np.concatenate([vs,ns,uv],axis=1),ix,m['material']))
assert sum(source_counts)==fam['source_triangles']
texture_cache={}
def mt(i,srgb):
 source=j['textures'][i]['source'];k=(source,srgb)
 if k not in texture_cache:texture_cache[k]=tex((SOURCE/j['images'][source]['uri']).read_bytes(),srgb)
 return texture_cache[k]
def ortho(i):
 ang=i*np.pi*.5;eye=np.array([np.sin(ang)*48.,h*.5,np.cos(ang)*48.]);target=np.array([0,h*.5,0]);f=target-eye;f/=np.linalg.norm(f);s=np.cross(f,[0,1,0]);s/=np.linalg.norm(s);up=np.cross(s,f);V=np.eye(4);V[:3,:3]=np.stack([s,up,-f]);V[:3,3]=-V[:3,:3]@eye
 PR=np.eye(4);PR[0,0]=PR[1,1]=2/extent;PR[2,2]=-2/(200.-.01);PR[2,3]=-(200.+.01)/(200.-.01);return PR@V,eye
viewport(0,0,W,H);enable(0x0B71);front(0x0901);clearcolor(0.,0.,0.,0.)
def render(i,modes):
 vp,eye=ortho(i);out={}
 for mode in modes:
  clear(0x00004000|0x00000100);use(p);matrix(p,'VP',vp);u3(loc(p,b'eye'),*eye);u1i(loc(p,b'mode'),mode)
  for n,slot in [(b'base_tex',0),(b'normal_tex',1),(b'rough_tex',2)]:u1i(loc(p,n),slot)
  for vao,count,mid in meshes:
   mat=j['materials'][mid];mr=mat['pbrMetallicRoughness'];base=mr['baseColorTexture'];nm=mat['normalTexture'];rt=mr['metallicRoughnessTexture']
   tr=base.get('extensions',{}).get('KHR_texture_transform',{});tf=tr.get('scale',[1.,1.])+tr.get('offset',[0.,0.]);u4(loc(p,b'uv_transform'),*tf);u1(loc(p,b'normal_scale'),nm.get('scale',1.));u1i(loc(p,b'leaf'),int(mid==1));u1i(loc(p,b'material_id'),mid)
   for slot,z,srgb in [(0,base,True),(1,nm,False),(2,rt,False)]:activate(0x84C0+slot);btex(0x0DE1,mt(z['index'],srgb))
   bindvao(vao);draw(0x0004,count,0x1405,None);assert err()==0
  finish();rgba=np.empty((H,W,4),dtype=np.uint8);read(0,0,W,H,0x1908,0x1401,rgba.ctypes.data_as(P));assert err()==0
  rgba=rgba[::-1].astype(np.float32)/255;mask=rgba[:,:,3];cov=mask.reshape(1024,2,1024,2).mean((1,3));pix=(rgba[:,:,:3]*mask[:,:,None]).reshape(1024,2,1024,2,3).mean((1,3));pix/=np.maximum(cov[:,:,None],1e-7)
  out[mode]=pix;out['cov']=cov
 return out
def oct_enc(n):
 n=n/np.maximum(np.linalg.norm(n,axis=-1,keepdims=True),1e-7);q=n[:,:,:2]/np.maximum(np.sum(abs(n),axis=-1,keepdims=True),1e-7);f=(1-abs(q[:,:,::-1]))*np.where(q>=0,1,-1);return np.where(n[:,:,2:3]<0,f,q)*.5+.5
def oct_dec(q):
 q=q*2-1;z=1-abs(q[:,:,0])-abs(q[:,:,1]);n=np.concatenate([q,z[:,:,None]],axis=-1);t=np.maximum(-z,0);n[:,:,:2]+=np.where(q>=0,-t[:,:,None],t[:,:,None]);return n/np.maximum(np.linalg.norm(n,axis=-1,keepdims=True),1e-7)
def srgb(a):return np.where(a<=.0031308,a*12.92,1.055*np.power(np.maximum(a,0),1/2.4)-.055)
def linear(a):return np.where(a<=.04045,a/12.92,np.power((a+.055)/1.055,2.4))
def write(a,path):Image.fromarray(np.clip(np.round(a*255),0,255).astype(np.uint8)).save(path,optimize=True)
rows=[]
for i in range(4):
 out=render(i,[0,1,2,6,3,4,5] if i==2 else [0,1,2,6]);cov=out['cov'];legacy=np.asarray(Image.open(SOURCE/f'{FAMILY}-card-{i}.png').convert('RGBA'));alpha=legacy[:,:,3].astype(np.float32)/255
 valid=cov>0;orig=alpha>.5;got=cov>.5;distance,inds=distance_transform_edt(~valid,return_indices=True);delta=distance[alpha>0];iou=float(np.sum(orig&got)/np.sum(orig|got));miss=float(np.sum(orig&~valid)/np.sum(orig))
 # Original opacity is byte-exact; actual geometry sample support matches prior gate.
 assert iou>.92 and miss<.001
 for k in [0,1,2,6]:out[k][~valid]=out[k][tuple(inds[:,~valid])]
 rgb=out[0];n=out[1]*2.-1.;n/=np.maximum(np.linalg.norm(n,axis=-1,keepdims=True),1e-7)
 packed=np.concatenate([oct_enc(n),out[2][:,:,:2]],axis=-1);albedo=np.concatenate([rgb,alpha[:,:,None]],axis=-1)
 write(albedo,ROOT/f'reflectance-{i}.png');write(packed,ROOT/f'normal-rough-leaf-{i}.png')
 assert np.array_equal(np.asarray(Image.open(ROOT/f'reflectance-{i}.png'))[:,:,3],legacy[:,:,3])
 assert np.max(abs(np.round(out[2][:,:,1]*255)-np.round(out[6][:,:,1]*255)))<=1
 write(out[6][:,:,2],ROOT/f'branch-weight-{i}.png')
 write(np.concatenate([out[0],cov[:,:,None]],axis=-1),ROOT/f'actual-source-coverage-{i}.png')
 row={'view':i,'alpha_bytes_exact':True,'mask_iou_at_0.5':iou,'opaque_original_without_any_source_sample_fraction':miss,'edge_distance_percentiles':np.percentile(delta,[95,99,100]).tolist(),'normal_map_quantization_p95_degrees':float(np.percentile(np.arccos(np.clip(np.sum(n[orig]*oct_dec(np.round(packed[:,:,:2]*255)/255)[orig],axis=-1),-1,1))*180/np.pi,95))}
 if i==2:
  a=linear(np.asarray(Image.open(ROOT/f'reflectance-{i}.png'))[:,:,:3]/255.);pk=np.asarray(Image.open(ROOT/f'normal-rough-leaf-{i}.png'))/255.;N=oct_dec(pk[:,:,:2]);rough=pk[:,:,2:3];leaf=pk[:,:,3:4];V=np.array([0.,0.,-1.])
  for mode,label,L,amb,beam in [(3,'clear',[-.43,.80,.46],.37,.9),(4,'rain',[.25,.65,-.71],.30,.18),(5,'night',[.67,.65,-.36],.014,.0015)]:
   L=np.array(L);L/=np.linalg.norm(L);HL=V+L;HL/=np.linalg.norm(HL);nl=np.sum(N*L,axis=-1,keepdims=True);nv=np.maximum(np.sum(N*V,axis=-1,keepdims=True),.0001);nh=np.maximum(np.sum(N*HL,axis=-1,keepdims=True),0);vh=max(np.dot(V,HL),0)
   aa=rough*rough;a2=aa*aa;D=a2/(np.pi*(nh*nh*(a2-1)+1)**2+.00001);kk=(rough+1)**2/8.;G=nv/(nv*(1-kk)+kk)*np.maximum(nl,0)/(np.maximum(nl,0)*(1-kk)+kk+.00001);F=.04+.96*(1-vh)**5;spec=D*G*F/np.maximum(4*nv*np.maximum(nl,0),.0001)
   back=np.array([.12,.20,.09])*leaf*np.maximum(-nl,0);new=srgb(np.clip(a*amb+beam*(a*(np.maximum(nl,0)*.96+back)+spec*np.maximum(nl,0)),0,1));old_rgb=legacy[:,:,:3]/255.
   if label=='rain':old_rgb=srgb(linear(old_rgb)*.46)
   if label=='night':old_rgb=srgb(linear(old_rgb)*amb)
   bg=np.array([.18,.20,.21]);composite=lambda rgb,m:rgb*m[:,:,None]+bg*(1-m[:,:,None])
   write(composite(out[mode],cov),ROOT/f'view2-{label}-actual-geometry-EGL.png');write(composite(old_rgb,alpha),ROOT/f'view2-{label}-old-card-reference.png');write(composite(new,alpha),ROOT/f'view2-{label}-relit-card-EGL.png')
   row[label+'_source_to_relit_card_mae_255']=float(np.mean(abs(out[mode][orig&got]-new[orig&got]))*255)
 rows.append(row);print(row,flush=True)
(ROOT/'family-bake-receipt.json').write_text(json.dumps({'scope':'family source-only raster, not native game, no acceptance','family':FAMILY,'source_semantics':semantic,'world_rule':'world_light_v1','renderer':gs(0x1F01).decode(),'source_sha_pins_exact':True,'source_triangles':source_counts,'rows':rows},indent=2)+'\n')
