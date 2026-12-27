"""Original procedural botanical specimens, meters, deterministic indexed PBR GLB.
Morphology informed by public botanical descriptions; not photographic scans.
No third-party geometry or images embedded.
"""
import json, math as m, random, struct, hashlib
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'assets/source-botany'; OUT.mkdir(exist_ok=True)
T=m.tau
def add(a,b):return tuple(x+y for x,y in zip(a,b))
def sub(a,b):return tuple(x-y for x,y in zip(a,b))
def mul(a,s):return tuple(x*s for x in a)
def dot(a,b):return sum(x*y for x,y in zip(a,b))
def cross(a,b):return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])
def norm(a):return mul(a,1/max(1e-10,m.sqrt(dot(a,a))))
UP=(0,1,0)
def axis(a,tilt=0):return (m.cos(a)*m.cos(tilt),m.sin(tilt),m.sin(a)*m.cos(tilt))
def linear(c):return tuple(((x+.055)/1.055)**2.4 if x>.04045 else x/12.92 for x in c)
def mix(a,b,t):return tuple(x+(y-x)*t for x,y in zip(a,b))
class Mesh:
    def __init__(self):self.p=[];self.n=[];self.c=[];self.i=[];self.uv=[]
    def grid(self,rows,cols,fn,reverse=False):
        start=len(self.p)
        for j in range(rows+1):
            for k in range(cols+1):
                p,c=fn(j/rows,k/cols)
                self.p.append(p);self.c.append(linear(tuple(min(1,max(0,x)) for x in c)));self.n.append((0.,0.,0.));self.uv.append((j/rows,k/cols))
        for j in range(rows):
            for k in range(cols):
                a=start+j*(cols+1)+k;b=a+1;c=a+cols+1;d=c+1
                tri=[a,c,b,b,c,d] if not reverse else [a,b,c,b,d,c]
                self.i.extend(tri)
        # Normals average triangles; tube seam averaged independently below.
        for k in range(len(self.i)-rows*cols*6,len(self.i),3):
            a,b,c=self.i[k:k+3];n=cross(sub(self.p[b],self.p[a]),sub(self.p[c],self.p[a]))
            for idx in (a,b,c):self.n[idx]=add(self.n[idx],n)
        for n in range(start,len(self.p)):
            self.n[n]=norm(self.n[n])
    def tube(self,points,radii,col,sides=7):
        # Smooth bent cylinder with cross sections along centerline.
        frames=[]
        for i,p in enumerate(points):
            d=norm(sub(points[min(len(points)-1,i+1)],points[max(0,i-1)]))
            e=norm(cross(d,(0,0,1) if abs(d[2])<.92 else (1,0,0)))
            f=norm(cross(d,e));frames.append((e,f))
        start=len(self.p)
        def fn(u,v):
            j=round(u*(len(points)-1));e,f=frames[j];a=v*T
            p=add(points[j],mul(add(mul(e,m.cos(a)),mul(f,m.sin(a))),radii[j]))
            return p,mul(col,.94+.06*m.sin(a*3+j*.7))
        self.grid(len(points)-1,sides,fn)
        # Force outward radial tube normals; no black seam.
        for j in range(len(points)):
            for k in range(sides+1):
                idx=start+j*(sides+1)+k
                self.n[idx]=norm(sub(self.p[idx],points[j]))
        # Correct triangle winding for cylindrical parametrization.
        if dot(cross(sub(self.p[self.i[-5]],self.p[self.i[-6]]),sub(self.p[self.i[-4]],self.p[self.i[-6]])),self.n[self.i[-6]])<0:
            for k in range(len(self.i)-(len(points)-1)*sides*6,len(self.i),3):self.i[k+1],self.i[k+2]=self.i[k+2],self.i[k+1]
    def leaf(self,p,d,length,width,roll,phase,low=False):
        d=norm(d);side=norm(cross(d,UP));side=norm(add(mul(side,m.cos(roll)),mul(cross(d,side),m.sin(roll))))
        up=norm(cross(side,d))
        if up[1]<0:up=mul(up,-1)
        def fn(t,v):
            q=v*2-1
            w=width*.5*(m.sin(m.pi*t)**.85) * (1.2-.38*t)
            z=length*(.12*m.sin(m.pi*t)-.16*t*t) - abs(q)*width*.10*m.sin(m.pi*t) 
            z+=.022*width*m.sin(11*m.pi*(t-.11*abs(q))+phase)*m.sin(m.pi*t)*abs(q)
            pt=add(p,add(mul(d,length*t),add(mul(side,q*w),mul(up,z))))
            base=mix((.23,.39,.11),(.44,.57,.21),.25+.30*t+.14*m.sin(phase+t*5))
            # Midrib and paired secondary venation, shaded softly.
            vein=max(0,1-abs(q)/.09)*.4
            branch=max(0,1-abs(m.sin((t-.16*abs(q))*m.pi*9))/.13)*.15
            c=mix(base,(.58,.67,.31),vein+branch)
            return pt,c
        self.grid(4 if low else 11,2 if low else 6,fn)
    def petal(self,p,a,L,W,color,phase,port=False,low=False):
        d=axis(a);s=axis(a+m.pi/2)
        def fn(t,v):
            q=2*v-1
            spread=(m.sin(m.pi*t*.91)**(.63 if port else .86))*(.73+.35*t)
            w=W*.5*spread
            # Cupped/radially twisted surface, slight scallop and heart notch.
            r=L*t*(1-(.09 if port else .03)*(1-abs(q))*t**6)
            y=L*(.12*m.sin(t*m.pi*.93)+(.22 if port else -.12)*t*t+.13*q*q*t)
            y+=L*.019*m.sin(phase+t*11+q*8)*t*t+L*.038*q*t
            pt=add(p,add(mul(d,r),add(mul(s,w*q),mul(UP,y))))
            val=.83+.17*t+.035*m.sin(phase+t*16+q*3)
            c=mix(mul(color,val),(.99,.96,.83) if not port else (.98,.68,.31),.24*(1-t)**4)
            return pt,c
        self.grid(4 if low else 12,2 if low else 8,fn)
def jasmine(seed,lod):
    rng=random.Random(seed);leaf=Mesh();stem=Mesh();petal=Mesh();center=Mesh();low=lod==1
    for a in range(16):
        ang=a*2.399963+rng.uniform(-.45,.45);d=axis(ang);h=rng.uniform(.24,.47);radius=rng.uniform(.13,.29);root=(rng.uniform(-.045,.045),0,rng.uniform(-.045,.045))
        points=[add(root,add(mul(d,radius*(i/7)**1.12 + .022*m.sin(i*.71+ang)*i/7),mul(UP,h*i/7))) for i in range(8)]
        stem.tube(points,[.0035*(1-i/8)+.0007 for i in range(8)],(.39,.35,.21),5 if low else 8)
        for ix in range(1,8):
            p=points[ix];theta=ang+ix*m.pi/2+rng.uniform(-.28,.28)
            for opp in (0,m.pi):
                dd=axis(theta+opp,rng.uniform(-.3,.38));L=rng.uniform(.043,.073)
                pet=add(p,mul(dd,.008))
                stem.tube([p,pet],[.00125,.00085],(.39,.43,.19),4)
                leaf.leaf(pet,dd,L,L*rng.uniform(.51,.73),rng.uniform(-.45,.45),rng.random()*T,low)
            if ix in (2,4,6):
                # Short lateral branch; paired opposite foliage along the shoot.
                d2=axis(theta+.48,rng.uniform(-.05,.65));end=add(p,mul(d2,.12))
                stem.tube([p,add(p,mul(d2,.052)),end],[.0023,.0016,.0009],(.30,.36,.16),6)
                for j in range(3):
                    pp=add(p,mul(d2,.034+.039*j))
                    for sign in (-1,1):leaf.leaf(pp,axis(theta+sign*1.2+.7*j,.26),rng.uniform(.04,.065),.032,rng.uniform(-.5,.5),rng.random()*T,low)
        # Terminal cymes, naturally sparse individual waxy white flowers.
        if rng.random()<.78:
            for j in range(rng.randint(1,3)):
                a2=ang+j*T/3+rng.uniform(-.8,.8);p=add(points[-1],mul(axis(a2,.60),rng.uniform(.011,.037)))
                stem.tube([points[-1],p],[.00135,.0009],(.40,.48,.20),5)
                n=rng.randint(5,8);rad=rng.uniform(.012,.019);rot=rng.random()*T
                for i in range(n):petal.petal(p,rot+i*T/n,rad,rng.uniform(.011,.017),(.94,.93,.86),rng.random()*T,False,low)
                center.tube([p,add(p,(0,.004,0))],[.0028,.0023],(.66,.65,.35),8)
    return {'stems':stem,'leaves':leaf,'petals':petal,'centers':center}
def portulaca(seed,lod):
    rng=random.Random(seed);leaf=Mesh();stem=Mesh();petal=Mesh();center=Mesh();low=lod==1
    for i in range(15):
        ang=i*2.399963+rng.uniform(-.37,.37);d=axis(ang);r=rng.uniform(.083,.19);h=rng.uniform(.035,.085)
        root=(rng.uniform(-.014,.014),.001,rng.uniform(-.014,.014));points=[add(root,add(mul(d,r*j/6),mul(UP,h*(j/6)**3))) for j in range(7)]
        stem.tube(points,[.0032*(1-j/8)+.0006 for j in range(7)],(.48,.29,.19),4 if low else 8)
        for j in range(1,7):
            if j in (2,4):
                theta=ang+rng.uniform(-1.3,1.3);d3=axis(theta,rng.uniform(.03,.25));L3=rng.uniform(.034,.059)
                ps3=[points[j],add(points[j],mul(d3,L3*.54)),add(points[j],add(mul(d3,L3),mul(UP,.009)))]
                stem.tube(ps3,[.0017,.0012,.00055],(.46,.28,.19),4 if low else 7)
                for kk in range(4):
                    pp=ps3[1 if kk<2 else 2];dir2=axis(theta+kk*2.3999,.5);ll=rng.uniform(.014,.026)
                    leaf.tube([pp,add(pp,mul(dir2,ll*.55)),add(pp,mul(dir2,ll))],[.0014,.0021,.00025],(.28,.45,.19),4 if low else 7)
            for k in range(3):
                a=ang+j*2.399+k*T/3+rng.uniform(-.5,.5);p=points[j];d2=axis(a,rng.uniform(.25,.92));L=rng.uniform(.014,.030)
                ps=[add(p,mul(d2,L*.48*t/3+L*.52*(t/3)**.7)) for t in range(4)]
                leaf.tube([ps[0],ps[1],ps[-1]] if low else ps,[.0016,.0024,.00025] if low else [.0016,.0024,.0016,.00025],(.28,.45,.19),4 if low else 7)
        if rng.random()<.80:
            p=add(points[-1],(0,.008,0));rad=rng.uniform(.017,.029);rot=rng.random()*T
            col=rng.choice([(.87,.31,.37),(.90,.52,.20),(.93,.76,.25),(.84,.30,.47)])
            for k in range(5):petal.petal(p,rot+k*T/5,rad,rad*1.0,col,rng.random()*T,True,low)
            # separate pollen-bearing stamens, irregular radial cluster
            for k in range(20):
                a=k*2.39996;rr=rng.uniform(.001,.0045);base=add(p,mul(axis(a),rr*.4))
                top=add(p,add(mul(axis(a),rr),mul(UP,rng.uniform(.004,.008))))
                if not low or k%4==0:center.tube([base,top],[.00032,.00058],(.96,.67,.12),4)
    return {'stems':stem,'leaves':leaf,'petals':petal,'centers':center}
def glb(path,meshes):
    binary=bytearray();views=[];accessors=[];primitives=[];materials=[]
    def accessor(rows,fmt,typ,target,bounds=False):
        while len(binary)%4:binary.append(0)
        off=len(binary);f=struct.Struct('<'+fmt)
        for row in rows:binary.extend(f.pack(*row) if isinstance(row,(tuple,list)) else f.pack(row))
        vi=len(views);views.append({'buffer':0,'byteOffset':off,'byteLength':len(binary)-off,'target':target})
        acc={'bufferView':vi,'componentType':5126 if fmt.endswith('f') else 5125,'count':len(rows),'type':typ}
        if bounds:acc.update(min=[min(x[k] for x in rows) for k in range(3)],max=[max(x[k] for x in rows) for k in range(3)])
        accessors.append(acc);return len(accessors)-1
    counts={}
    for name,mesh in meshes.items():
        if not mesh.i:continue
        mat=len(materials);materials.append({'name':name,'doubleSided':name in ('leaves','petals'),'pbrMetallicRoughness':{'baseColorFactor':[1,1,1,1],'metallicFactor':0,'roughnessFactor':{'stems':.84,'leaves':.43,'petals':.66,'centers':.74}[name]}})
        primitives.append({'attributes':{'POSITION':accessor(mesh.p,'3f','VEC3',34962,True),'NORMAL':accessor(mesh.n,'3f','VEC3',34962),'COLOR_0':accessor(mesh.c,'3f','VEC3',34962),'TEXCOORD_0':accessor(mesh.uv,'2f','VEC2',34962)},'indices':accessor(mesh.i,'I','SCALAR',34963),'material':mat})
        counts[name]={'triangles':len(mesh.i)//3,'vertices':len(mesh.p)}
    while len(binary)%4:binary.append(0)
    doc={'asset':{'version':'2.0','generator':'ELY Farm original botanical generator'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':[{'mesh':0,'name':path.stem}],'meshes':[{'primitives':primitives}],'materials':materials,'buffers':[{'byteLength':len(binary)}],'bufferViews':views,'accessors':accessors}
    data=json.dumps(doc,separators=(',',':')).encode()
    data+=b' '*((-len(data))%4)
    path.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(data)+8+len(binary))+struct.pack('<I4s',len(data),b'JSON')+data+struct.pack('<I4s',len(binary),b'BIN\0')+binary)
    pos=[p for mesh in meshes.values() for p in mesh.p]
    return {'file':path.name,'sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'mesh_parts':counts,'bounds_m':[[min(p[k] for p in pos) for k in range(3)],[max(p[k] for p in pos) for k in range(3)]]}
manifest={'type':'Original procedural botanical approximations for independent lookdev; not scans or accepted quality','references':{'jasmine':['https://www.nparks.gov.sg/florafaunaweb/flora/4/3/4343','https://www.nparks.gov.sg/florafaunaweb/flora/5/2/5208'],'portulaca':['https://plants.ces.ncsu.edu/plants/portulaca-grandiflora/']},'specimens':[]}
for name,fn in [('jasmine',jasmine),('portulaca',portulaca)]:
    for variant in range(2):
        for lod in (0,1):
            result=glb(OUT/f'{name}-{variant}-lod{lod}.glb',fn(8301+variant*543,lod))
            manifest['specimens'].append(result)
# Verify LOD retains original spatial bounds (small tessellation variation allowed).
for i in range(0,len(manifest['specimens']),2):
    a,b=manifest['specimens'][i:i+2]
    delta=max(abs(x-y) for aa,bb in zip(a['bounds_m'],b['bounds_m']) for x,y in zip(aa,bb))
    assert delta<.025,(a['file'],b['file'],delta)
    b['bounds_delta_from_lod0_m']=delta
    ratio=sum(x['triangles'] for x in b['mesh_parts'].values())/sum(x['triangles'] for x in a['mesh_parts'].values()); b['triangle_ratio_from_lod0']=ratio
    assert ratio<.40,(a['file'],b['file'],ratio)
(OUT/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('BOTANY_GENERATED',[(s['file'],sum(p['triangles'] for p in s['mesh_parts'].values())) for s in manifest['specimens']])
