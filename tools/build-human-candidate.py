"""Build a clothed, skinned CC0 MakeHuman adult candidate as GLB.

Original morphology, topology, texture, clothing proxy and deform weights come
from the verified official source files. No exposed body-under-clothes mesh is
exported: the official clothes/shoes vertex deletion masks remove hidden faces.
Original system skin and garment maps are used, not invented human primitives.
"""
import math,json,struct,hashlib,io,sys
from pathlib import Path
from collections import defaultdict
import numpy as np
from PIL import Image, ImageFilter
ROOT=Path(__file__).resolve().parents[1]
CACHE=ROOT/'assets/foliage-cache/human';CORE=CACHE/'core';PACK=CACHE/'pack'
OUT=ROOT/'assets/source-human-candidate';OUT.mkdir(exist_ok=True)
DETAIL='--detail' in sys.argv
def obj(path):
    verts=[];uv=[];faces=[];g='default'
    for line in path.read_text(encoding='utf-8-sig',errors='replace').splitlines():
        a=line.split()
        if not a:continue
        if a[0]=='v':verts.append(tuple(map(float,a[1:4])))
        elif a[0]=='vt':uv.append((float(a[1]),1-float(a[2])))
        elif a[0]=='g':g=' '.join(a[1:])
        elif a[0]=='f':
            corners=[]
            for s in a[1:]:
                q=s.split('/');vi=int(q[0]);ui=int(q[1]) if len(q)>1 and q[1] else 1
                corners.append((vi-1 if vi>0 else len(verts)+vi,ui-1 if ui>0 else len(uv)+ui))
            for j in range(1,len(corners)-1):faces.append((g,(corners[0],corners[j],corners[j+1])))
    return np.asarray(verts,dtype=np.float64),np.asarray(uv,dtype=np.float64),faces
def add_target(verts,path):
    for l in path.open(encoding='utf-8-sig'):
        q=l.split()
        if len(q)==4 and q[0].isdigit():verts[int(q[0])]+=np.array(list(map(float,q[1:])))
base,body_uv,body_fs=obj(CORE/'3dobjs/base.obj')
assert len(base)==19158
for name in ['asian-male-young.target','universal-male-young-averagemuscle-averageweight.target']:
    add_target(base,CORE/'targets/macrodetails'/name)
body_faces=[f for g,f in body_fs if g=='body']
body_indices={v for face in body_faces for v,u in face}
lo=min(base[i,1] for i in body_indices);hi=max(base[i,1] for i in body_indices)
scale=1.73/(hi-lo)
def world(v):
    result=np.asarray(v,dtype=np.float64).copy()
    result[...,0]*=-scale;result[...,1]=(result[...,1]-lo)*scale;result[...,2]*=-scale
    return result
body_pos=world(base)
skeleton=json.loads((CORE/'rigs/default.mhskel').read_text())
rig_weights=json.loads((CORE/'rigs/default_weights.mhw').read_text())['weights']
bones=skeleton['bones'];children=defaultdict(list)
for bone,data in bones.items():children[data['parent']].append(bone)
bone_order=[]
def visit(n):
    bone_order.append(n)
    for k in children[n]:visit(k)
for root in children[None]:visit(root)
assert len(bone_order)==len(bones)==163
bone_index={n:i for i,n in enumerate(bone_order)}
joint_centers={k:body_pos[v].mean(axis=0) for k,v in skeleton['joints'].items()}
def unit(v,default=None):
    length=np.linalg.norm(v)
    return v/length if length>1e-9 else np.asarray(default if default is not None else [0,1,0],dtype=float)
def rest_global(n):
    meta=bones[n];head=joint_centers[meta['head']];tail=joint_centers[meta['tail']]
    y=unit(tail-head);plane=skeleton['planes'].get(meta.get('rotation_plane'),[])
    normal=np.cross(joint_centers[plane[1]]-joint_centers[plane[0]],joint_centers[plane[2]]-joint_centers[plane[0]]) if len(plane)==3 else np.array([0,0,1.])
    z=normal-y*np.dot(normal,y)
    if np.linalg.norm(z)<1e-7:
        fallback=np.array([0,0,1.]) if abs(y[2])<.9 else np.array([1,0,0.])
        z=fallback-y*np.dot(fallback,y)
    z=unit(z,[0,0,1]);x=unit(np.cross(y,z),[1,0,0]);z=unit(np.cross(x,y),[0,0,1])
    matrix=np.eye(4);matrix[:3,:3]=np.column_stack([x,y,z]);matrix[:3,3]=head
    assert abs(np.linalg.det(matrix[:3,:3])-1)<.0001
    return matrix
globals_={n:rest_global(n) for n in bone_order}
def quat(R):
    # Unit rotation quaternion xyzw from orthonormal matrix.
    trace=np.trace(R)
    if trace>0:
        s=math.sqrt(trace+1)*2; q=[(R[2,1]-R[1,2])/s,(R[0,2]-R[2,0])/s,(R[1,0]-R[0,1])/s,.25*s]
    else:
        i=int(np.argmax(np.diag(R)));j=(i+1)%3;k=(i+2)%3;s=math.sqrt(max(1e-12,1+R[i,i]-R[j,j]-R[k,k]))*2
        q=[0.,0.,0.,0.];q[i]=.25*s;q[j]=(R[j,i]+R[i,j])/s;q[k]=(R[k,i]+R[i,k])/s;q[3]=(R[k,j]-R[j,k])/s
    return list(unit(np.asarray(q),[0,0,0,1]))
weights=[defaultdict(float) for _ in base]
for name,rows in rig_weights.items():
    assert name in bone_index
    for i,w in rows:weights[i][bone_index[name]]+=w
def top4(w):
    items=sorted(((k,max(0,float(v))) for k,v in w.items() if v>0),key=lambda x:-x[1])[:4]
    if not items:items=[(bone_index['root'],1.)]
    s=sum(x[1] for x in items)
    js=[x[0] for x in items];vs=[x[1]/s for x in items];return js+[0]*(4-len(js)),vs+[0.]*(4-len(vs))
def parse_proxy(path):
    factors=np.ones(3);rows=[];delete=set();mode='header'
    for line in path.read_text(encoding='utf-8-sig',errors='replace').splitlines():
        q=line.split()
        if not q or q[0].startswith('#'):continue
        if q[0] in ['x_scale','y_scale','z_scale']:
            k='xyz'.index(q[0][0]);i,j=int(q[1]),int(q[2]);factors[k]=abs(base[i,k]-base[j,k])/float(q[3]);continue
        if q[0]=='verts':mode='verts';continue
        if q[0]=='delete_verts':mode='delete';continue
        if mode=='verts' and q[0].lstrip('-').isdigit():
            if len(q)==1:rows.append(([int(q[0])],[1.],np.zeros(3)))
            elif len(q)==9:rows.append((list(map(int,q[:3])),list(map(float,q[3:6])),np.asarray(list(map(float,q[6:])))*factors))
            continue
        if mode=='delete':
            i=0
            while i<len(q):
                if not q[i].isdigit():break
                a=int(q[i]);b=a
                if i+2<len(q) and q[i+1]=='-' and q[i+2].isdigit():b=int(q[i+2]);i+=2
                delete.update(range(a,b+1));i+=1
    return rows,delete
def proxy_geometry(stem):
    old,uv,faces=obj(stem.with_suffix('.obj'));rows,delete=parse_proxy(stem.with_suffix('.mhclo'))
    assert len(rows)==len(old),(stem,len(rows),len(old))
    positions=[];ww=[]
    for ids,coef,offset in rows:
        positions.append(np.sum(base[ids]*np.asarray(coef)[:,None],axis=0)+offset)
        w=defaultdict(float)
        for i,a in zip(ids,coef):
            for j,b in weights[i].items():w[j]+=max(a,0)*b
        ww.append(w)
    custom=stem.with_suffix('.mhw')
    if custom.exists():
        raw=json.loads(custom.read_text())['weights'];provided=[defaultdict(float) for _ in old]
        for n,ls in raw.items():
            if n in bone_index:
                for i,v in ls:
                    if i<len(old):provided[i][bone_index[n]]+=v
        ww=[p if p else w for p,w in zip(provided,ww)]
    return world(np.asarray(positions)),uv,[f for g,f in faces],ww,delete
# Actual adult workwear, shoe and alpha hair from the official CC0 system pack.
suit=PACK/'clothes/male_worksuit01/male_worksuit01';shoes=PACK/'clothes/shoes02/shoes02'
hair=PACK/'hair/short04/short04';brow=PACK/'eyebrows/eyebrow001/eyebrow001';lashes=PACK/'eyelashes/eyelashes01/eyelashes01';eyes=CORE/'eyes/low-poly/low-poly'
assets={}
for name,stem in [('workwear',suit),('shoes',shoes),('hair',hair),('eyebrows',brow),('eyelashes',lashes),('eyes',eyes)]:
    assets[name]=proxy_geometry(stem)
hidden=assets['workwear'][4]|assets['shoes'][4]
visible_body=[face for face in body_faces if not all(i in hidden for i,u in face)]
original_body_triangles=len(body_faces);original_visible_triangles=len(visible_body)
assert len(visible_body)<len(body_faces)*.7 and len(visible_body)>2000

def loop_body_detail(positions,uv,faces,skin,visible):
    # One topology-preserving Loop subdivision level, performed on the
    # original body mesh BEFORE the official garment deletion mask. UV seams
    # are duplicated per corner, while bone influences follow the exact same
    # affine subdivision stencil as the positions.
    neighbor=defaultdict(set);edge_opp=defaultdict(list)
    for face in faces:
        a,b,c=[i for i,t in face]
        for i,j,k in [(a,b,c),(b,c,a),(c,a,b)]:
            edge_opp[tuple(sorted((i,j)))].append(k)
            neighbor[i].add(j);neighbor[j].add(i)
    border=defaultdict(list)
    for (a,b),op in edge_opp.items():
        if len(op)==1:border[a].append(b);border[b].append(a)
    def blend(ids,coeff):
        p=np.sum(positions[ids]*np.asarray(coeff)[:,None],axis=0);w=defaultdict(float)
        for i,c in zip(ids,coeff):
            for j,v in skin[i].items():w[j]+=c*v
        return p,w
    newpos=positions.copy().tolist();newskin=list(skin)
    for i,ns in neighbor.items():
        if len(border[i])>=2:
            pp,ww=blend([i,border[i][0],border[i][1]],[.75,.125,.125])
        else:
            k=len(ns);beta=3/16 if k==3 else 3/(8*k)
            pp,ww=blend([i]+sorted(ns),[1-k*beta]+[beta]*k)
        newpos[i]=pp.tolist();newskin[i]=ww
    edges={}
    for (i,j),op in edge_opp.items():
        if len(op)==2:pp,ww=blend([i,j,op[0],op[1]],[.375,.375,.125,.125])
        else:pp,ww=blend([i,j],[.5,.5])
        edges[(i,j)]=len(newpos);newpos.append(pp.tolist());newskin.append(ww)
    uvout=uv.tolist();uv_cache={};all_new=[];vis_new=[];visible=set(visible)
    def uv_mid(a,b):
        key=tuple(sorted((a,b)))
        if key not in uv_cache:uv_cache[key]=len(uvout);uvout.append(((uv[a]+uv[b])*.5).tolist())
        return uv_cache[key]
    for face in faces:
        (a,ua),(b,ub),(c,uc)=face
        ab=(edges[tuple(sorted((a,b)))],uv_mid(ua,ub))
        bc=(edges[tuple(sorted((b,c)))],uv_mid(ub,uc))
        ca=(edges[tuple(sorted((c,a)))],uv_mid(uc,ua))
        fs=[((a,ua),ab,ca),(ab,(b,ub),bc),(ca,bc,(c,uc)),(ab,bc,ca)]
        all_new.extend(fs)
        if face in visible:vis_new.extend(fs)
    return np.asarray(newpos),np.asarray(uvout),all_new,newskin,vis_new
if DETAIL:
    body_pos,body_uv,body_faces,weights,visible_body=loop_body_detail(body_pos,body_uv,body_faces,weights,visible_body)

# Compute smooth vertex normals across original faces then split UV seams.
def mesh_arrays(positions,uv,faces,skin,norm_faces=None):
    normals=np.zeros_like(positions)
    for face in norm_faces if norm_faces is not None else faces:
        ids=[x[0] for x in face];a,b,c=positions[ids]
        normal=np.cross(b-a,c-a)
        for i in ids:normals[i]+=normal
    length=np.linalg.norm(normals,axis=1);normals[length>1e-10]/=length[length>1e-10,None]
    normals[length<=1e-10]=[0,1,0]
    outp=[];outn=[];outuv=[];js=[];ws=[];indices=[];memo={}
    for face in faces:
        ids=[]
        for vi,ti in face:
            key=(vi,ti)
            if key not in memo:
                memo[key]=len(outp);outp.append(positions[vi]);outn.append(normals[vi]);outuv.append(uv[ti]);j,w=top4(skin[vi]);js.append(j);ws.append(w)
            ids.append(memo[key])
        indices.extend(ids)
    return [np.asarray(outp,np.float32),np.asarray(outn,np.float32),np.asarray(outuv,np.float32),np.asarray(js,np.uint16),np.asarray(ws,np.float32),np.asarray(indices,np.uint32)]
binary=bytearray();views=[];accessors=[];primitives=[];materials=[];images=[];textures=[];nodes=[]
def view(data,target=None):
    while len(binary)%4:binary.append(0)
    at=len(binary);binary.extend(data);v={'buffer':0,'byteOffset':at,'byteLength':len(data)}
    if target:v['target']=target
    views.append(v);return len(views)-1
def accessor(a,typ,ct,target=None,bounds=False):
    a=np.ascontiguousarray(a);v=view(a.tobytes(),target);rec={'bufferView':v,'componentType':ct,'count':len(a),'type':typ}
    if bounds:rec.update(min=a.min(axis=0).astype(float).tolist(),max=a.max(axis=0).astype(float).tolist())
    accessors.append(rec);return len(accessors)-1
def image_texture(path,maxsize=2048,alpha=False,normal=False):
    im=Image.open(path);im.thumbnail((maxsize,maxsize),Image.Resampling.LANCZOS)
    buf=io.BytesIO()
    if alpha or normal:
        im=im.convert('RGBA' if alpha else 'RGB');im.save(buf,format='PNG',optimize=True);mime='image/png'
    else:
        im=im.convert('RGB');im.save(buf,format='JPEG',quality=92,subsampling=0,optimize=True);mime='image/jpeg'
    i=len(images);images.append({'name':Path(path).stem,'bufferView':view(buf.getvalue()),'mimeType':mime})
    textures.append({'source':i,'sampler':0});return len(textures)-1
def material(name,diff,rough,alpha=False,normal=None,ao=None,scale_normal=.55):
    record={'name':name,'doubleSided':alpha,'pbrMetallicRoughness':{'baseColorTexture':{'index':image_texture(diff,2048,alpha)},'metallicFactor':0.,'roughnessFactor':rough}}
    if alpha:record.update(alphaMode='MASK',alphaCutoff=.38)
    if normal:record['normalTexture']={'index':image_texture(normal,1024,False,True),'scale':scale_normal}
    if ao:record['occlusionTexture']={'index':image_texture(ao,1024),'strength':.70}
    materials.append(record);return len(materials)-1
skin_path=PACK/'skins/young_asian_male/young_lightskinned_male_diffuse3.png'
# Very subtle detail normal derived from a high-pass of the real skin photograph.
# Not misrepresented as a measured normal map or biometric reconstruction.
cache_norm=CACHE/'skin-detail-normal.png'
im=Image.open(skin_path).convert('L');im.thumbnail((2048,2048))
a=np.asarray(im,dtype=float)/255.;b=np.asarray(im.filter(ImageFilter.GaussianBlur(2.2)),dtype=float)/255.
gy,gx=np.gradient(a-b);normal=np.dstack([gx*1.0,-gy*1.0,np.ones_like(a)])
normal/=np.linalg.norm(normal,axis=2)[...,None];Image.fromarray(np.uint8(np.clip(normal*.5+.5,0,1)*255)).save(cache_norm)
skinmat=material('Human skin - genuine MakeHuman CC0 texture',skin_path,.53,normal=cache_norm,scale_normal=.30)
wearmat=material('Farm workwear - CC0 original PBR',suit.parent/'male_worksuit01_diffuse.png',.79,normal=suit.parent/'male_worksuit01_normal.png',ao=suit.parent/'male_worksuit01_ao.png',scale_normal=.68)
shoemat=material('Work shoes',shoes.parent/'shoes02_diffuse.png',.73)
hairmat=material('Short hair cards',hair.parent/'short04_diffuse.png',.69,alpha=True)
browmat=material('Eyebrow hairs',brow.parent/'eyebrow001.png',.75,alpha=True)
lastmat=material('Eyelashes',lashes.parent/'eyelashes01.png',.78,alpha=True)
eyemat=material('Brown eyes',PACK/'eyes/materials/brown_eye.png',.24)
report=[]
def emit(name,arrays,mat):
    pos,nor,tex,joints,w,idx=arrays
    assert len(pos)>0 and np.max(abs(w.sum(axis=1)-1))<1e-5 and joints.max()<len(bones)
    p={'attributes':{'POSITION':accessor(pos,'VEC3',5126,34962,True),'NORMAL':accessor(nor,'VEC3',5126,34962),'TEXCOORD_0':accessor(tex,'VEC2',5126,34962),'JOINTS_0':accessor(joints,'VEC4',5123,34962),'WEIGHTS_0':accessor(w,'VEC4',5126,34962)},'indices':accessor(idx,'SCALAR',5125,34963),'material':mat}
    primitives.append(p);report.append({'part':name,'vertices':len(pos),'triangles':len(idx)//3,'bounds_m':[pos.min(axis=0).tolist(),pos.max(axis=0).tolist()]})
emit('visible clothed body (face/hands)',mesh_arrays(body_pos,body_uv,visible_body,weights,body_faces),skinmat)
for name,mat in [('workwear',wearmat),('shoes',shoemat),('hair',hairmat),('eyebrows',browmat),('eyelashes',lastmat),('eyes',eyemat)]:
    pos,uv,fs,ww,deleted=assets[name];emit(name,mesh_arrays(pos,uv,fs,ww),mat)
# Bone transform tree, real skin inverse-bind matrices.
nodes.append({'name':'ELY Farmer Candidate','children':[1,2]})
nodes.append({'name':'Skinned clothed farmer','mesh':0,'skin':0})
for n in bone_order:
    parent=bones[n]['parent']
    local=globals_[n] if parent is None else np.linalg.inv(globals_[parent])@globals_[n]
    rec={'name':n,'translation':local[:3,3].tolist(),'rotation':quat(local[:3,:3])}
    if children[n]:rec['children']=[2+bone_index[k] for k in children[n]]
    nodes.append(rec)
inverse=np.asarray([np.linalg.inv(globals_[n]).flatten(order='F') for n in bone_order],np.float32)
sk={'name':'MakeHuman official full body rig','inverseBindMatrices':accessor(inverse,'MAT4',5126),'joints':[2+i for i in range(len(bones))],'skeleton':2}
while len(binary)%4:binary.append(0)
doc={'asset':{'version':'2.0','generator':'ELY Farm verified clothed MakeHuman candidate'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':nodes,'meshes':[{'name':'Clothed adult farmer','primitives':primitives}],'skins':[sk],'materials':materials,'images':images,'textures':textures,'samplers':[{'magFilter':9729,'minFilter':9987,'wrapS':10497,'wrapT':10497}],'buffers':[{'byteLength':len(binary)}],'bufferViews':views,'accessors':accessors}
data=json.dumps(doc,separators=(',',':')).encode();data+=b' '*((-len(data))%4)
target=OUT/('farmer-adult-asian-rigged-detail.glb' if DETAIL else 'farmer-adult-asian-rigged.glb')
target.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(data)+8+len(binary))+struct.pack('<I4s',len(data),b'JSON')+data+struct.pack('<I4s',len(binary),b'BIN\0')+binary)
manifest={'type':'CC0 actual MakeHuman body mesh and rig, clothed adult male Asian morphology; independent candidate only','source_manifest':json.loads((CACHE/'source-manifest.json').read_text()),'file':target.name,'sha256':hashlib.sha256(target.read_bytes()).hexdigest(),'bytes':target.stat().st_size,'body_height_target_m':1.73,'bone_count':len(bones),'parts':report,'body_triangle_count_original':original_body_triangles,'original_visible_body_triangles':original_visible_triangles,'body_triangle_count_at_lod':len(body_faces),'visible_body_triangles':len(visible_body),'hidden_body_faces_removed':len(body_faces)-len(visible_body),'skin_weights_normalized_top4':True,'body_detail_subdivision':1 if DETAIL else 0,'animation_status':'rest rig only, needs native import, posed visual review and actual motion tests'}
(OUT/('manifest-detail.json' if DETAIL else 'manifest.json')).write_text(json.dumps(manifest,indent=2)+'\n')
print('RIGGED_CLOTHED_HUMAN_GENERATED',target.name,'bones',len(bones),'triangles',sum(p['triangles'] for p in report),'bytes',target.stat().st_size)
print('VISIBLE_BODY',len(body_faces),len(visible_body),'parts',[(p['part'],p['triangles']) for p in report])
