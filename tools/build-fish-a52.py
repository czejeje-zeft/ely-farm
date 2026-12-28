"""Original metre-scale fish specimens: species-specific body morphology and
procedural scale PBR, not a copied scan or taxonomic identification aid."""
from pathlib import Path
import numpy as np, json, struct, io, hashlib
from PIL import Image
from scipy.ndimage import gaussian_filter
from scipy.interpolate import PchipInterpolator
OUT=Path('assets/source-fish-a52');OUT.mkdir(exist_ok=True)
LOW=False
SPECS={
'sepat':dict(length=.22,rx=.065,ry=.155,profile=[(0,.22,.30),(.1,.72,.74),(.23,1.,1.),(.45,.93,.90),(.65,.66,.61),(.82,.41,.40),(1,.18,.22)],color=[(111,123,89),(185,183,137),(206,196,151)],fin=(112,124,92),pattern='stripe',dorsal=(.43,.91,.060),anal=(.30,.98,.079),feelers=True,source='https://www.fishbase.se/Fieldguide/FieldGuideSummary.php?genusname=Trichopodus&speciesname=pectoralis'),
'gabus':dict(length=.43,rx=.099,ry=.094,profile=[(0,.52,.42),(.08,.95,.70),(.21,1.,.90),(.42,.89,1.),(.64,.70,.76),(.83,.44,.51),(1,.23,.35)],color=[(54,60,42),(116,112,71),(191,178,132)],fin=(77,80,49),pattern='mottle',dorsal=(.23,.99,.045),anal=(.60,.99,.040),source='https://www.fishbase.se/physiology/Channa_striata'),
'lele':dict(length=.31,rx=.105,ry=.092,profile=[(0,.55,.42),(.10,1.,.65),(.23,.97,.87),(.40,.84,1.),(.62,.64,.79),(.81,.40,.48),(1,.20,.28)],color=[(49,49,50),(92,88,83),(169,155,133)],fin=(76,70,66),pattern='smooth',dorsal=(.19,.99,.048),anal=(.49,.99,.050),barbels=True,source='https://www.fishbase.se/physiology/Clarias_batrachus'),
'nila':dict(length=.27,rx=.082,ry=.186,profile=[(0,.25,.29),(.10,.73,.74),(.25,1.,1.),(.45,.94,.96),(.65,.70,.65),(.83,.41,.36),(1,.18,.24)],color=[(76,89,65),(156,169,143),(211,211,185)],fin=(105,122,104),pattern='bars',dorsal=(.22,.93,.080),anal=(.65,.93,.064),source='https://www.fao.org/fishery/docs/DOCUMENT/aquaculture/CulturedSpecies/file/en/en_niletilapia.htm'),
'gurame':dict(length=.36,rx=.086,ry=.207,profile=[(0,.24,.30),(.12,.72,.72),(.29,1.,1.),(.48,.97,.93),(.67,.73,.66),(.84,.40,.39),(1,.19,.24)],color=[(79,86,66),(143,145,113),(181,176,144)],fin=(105,111,78),pattern='subtle',dorsal=(.27,.94,.062),anal=(.40,.98,.087),feelers=True,source='https://www.fishbase.se/Fieldguide/FieldGuideSummary.php?genusname=Osphronemus&speciesname=goramy')}
# Refine rounded snouts, deep or long bodies, smaller live eyes and peduncle
# separately for each species after native close-up review of revision 1.
SPECS['sepat'].update(rx=.059,ry=.164,profile=[(0,.025,.025),(.025,.45,.30),(.075,.75,.58),(.17,.91,.88),(.32,1.,1.),(.50,.87,.90),(.70,.60,.64),(.86,.38,.37),(1,.22,.25)],tail=(.128,.18,.055),eye=.025,dorsal=(.40,.86,.055),anal=(.27,.97,.095))
SPECS['gabus'].update(rx=.103,ry=.087,profile=[(0,.06,.07),(.022,.66,.48),(.075,.99,.68),(.20,1.,.83),(.39,.88,1.),(.58,.72,.92),(.76,.50,.60),(.92,.30,.39),(1,.23,.31)],tail=(.115,.16,.08),eye=.018,dorsal=(.20,.99,.054),anal=(.59,.99,.041))
SPECS['lele'].update(rx=.102,ry=.074,profile=[(0,.09,.05),(.02,.78,.45),(.06,1.,.65),(.14,.96,.75),(.35,.79,1.),(.55,.63,.82),(.74,.43,.59),(.90,.27,.34),(1,.19,.25)],tail=(.083,.15,.075),eye=.012,dorsal=(.16,.99,.044),anal=(.46,.99,.058))
SPECS['nila'].update(rx=.080,ry=.198,profile=[(0,.025,.025),(.022,.36,.25),(.07,.68,.52),(.15,.91,.82),(.30,1.,1.),(.47,.91,.95),(.66,.65,.61),(.86,.40,.32),(1,.24,.25)],tail=(.137,.20,.016),eye=.026,dorsal=(.18,.94,.102),anal=(.66,.95,.070))
SPECS['gurame'].update(rx=.080,ry=.220,profile=[(0,.035,.035),(.028,.40,.28),(.075,.67,.53),(.18,.92,.82),(.33,1.,1.),(.52,.91,.98),(.70,.69,.70),(.86,.42,.38),(1,.24,.27)],tail=(.132,.17,.067),eye=.021,dorsal=(.29,.96,.079),anal=(.39,.98,.090))
for sp in SPECS.values():
 a=np.array(sp['profile']);sp['interp']=(PchipInterpolator(a[:,0],a[:,1]),PchipInterpolator(a[:,0],a[:,2]))
class GLB:
 def __init__(self):
  self.buf=bytearray();self.d={'asset':{'version':'2.0','generator':'ELY Farm original morphology specimens A52'},'scene':0,'scenes':[{'nodes':[]}],'nodes':[],'meshes':[],'materials':[],'images':[],'textures':[],'samplers':[{'magFilter':9729,'minFilter':9987,'wrapS':10497,'wrapT':10497}],'accessors':[],'bufferViews':[],'buffers':[]}
 def view(self,raw,target=None):
  while len(self.buf)%4:self.buf.append(0)
  i=len(self.d['bufferViews']);v={'buffer':0,'byteOffset':len(self.buf),'byteLength':len(raw)}
  if target:v['target']=target
  self.d['bufferViews'].append(v);self.buf.extend(raw);return i
 def accessor(self,a,kind,target):
  a=np.asarray(a);a=a.astype('<u4' if kind=='SCALAR' else '<f4');n=len(self.d['accessors']);v={'bufferView':self.view(a.tobytes(),target),'componentType':5125 if kind=='SCALAR' else 5126,'count':len(a),'type':kind}
  if kind in ('VEC3','SCALAR'):v['min']=np.min(a,axis=0).reshape(-1).tolist();v['max']=np.max(a,axis=0).reshape(-1).tolist()
  self.d['accessors'].append(v);return n
 def tex(self,a):
  im=Image.fromarray(np.clip(a,0,255).astype('uint8'));b=io.BytesIO();im.save(b,format='PNG');i=len(self.d['images']);self.d['images'].append({'bufferView':self.view(b.getvalue()),'mimeType':'image/png'});ti=len(self.d['textures']);self.d['textures'].append({'source':i,'sampler':0});return {'index':ti}
 def material(self,name,color=(1,1,1,1),rough=.65,metal=0,tex=None,normal=None,blend=False):
  p={'baseColorFactor':list(color),'roughnessFactor':rough,'metallicFactor':metal};
  if tex is not None:p['baseColorTexture']=self.tex(tex)
  m={'name':name,'pbrMetallicRoughness':p,'doubleSided':True}
  if normal is not None:m['normalTexture']={**self.tex(normal),'scale':.35}
  if blend:m['alphaMode']='BLEND'
  self.d['materials'].append(m);return len(self.d['materials'])-1
 def mesh(self,name,v,f,mat,uv=None):
  v=np.asarray(v,float);f=np.asarray(f,np.uint32);face=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]);normal=np.zeros_like(v)
  for i in range(3):np.add.at(normal,f[:,i],face)
  norm=np.linalg.norm(normal,axis=1);normal/=np.maximum(norm[:,None],1e-10)
  at={'POSITION':self.accessor(v,'VEC3',34962),'NORMAL':self.accessor(normal,'VEC3',34962)}
  if uv is not None:at['TEXCOORD_0']=self.accessor(uv,'VEC2',34962)
  m=len(self.d['meshes']);self.d['meshes'].append({'name':name,'primitives':[{'attributes':at,'indices':self.accessor(f.ravel(),'SCALAR',34963),'material':mat}]});n=len(self.d['nodes']);self.d['nodes'].append({'name':name,'mesh':m});self.d['scenes'][0]['nodes'].append(n)
 def save(self,f):
  while len(self.buf)%4:self.buf.append(0)
  self.d['buffers']=[{'byteLength':len(self.buf)}];j=json.dumps(self.d,separators=(',',':')).encode();j+=b' '*((-len(j))%4);data=struct.pack('<4sII',b'glTF',2,12+8+len(j)+8+len(self.buf))+struct.pack('<II',len(j),0x4e4f534a)+j+struct.pack('<II',len(self.buf),0x004e4942)+self.buf;f.write_bytes(data);return hashlib.sha256(data).hexdigest()
def profile(s,t):
 return float(s['interp'][0](t))*s['rx']*s['length'],float(s['interp'][1](t))*s['ry']*s['length']
def z(s,t):return s['length']*(.43-.76*t)
def bodytex(s,seed):
 rng=np.random.default_rng(seed);h,w=512,1024;y,x=np.mgrid[0:h,0:w];t=x/(w-1);theta=y/(h-1)*2*np.pi;top=np.sin(theta);dark,mid,bottom=np.array(s['color'])
 c=mid+np.maximum(top,0)[...,None]**.68*(dark-mid)+np.maximum(-top,0)[...,None]**.8*(bottom-mid)
 mott=gaussian_filter(rng.normal(size=(h,w)),6);mott/=max(mott.std(),1e-5);broad=gaussian_filter(rng.normal(size=(h,w)),22);broad/=max(broad.std(),1e-5)
 band=np.zeros_like(t)
 if s['pattern']=='stripe':band=.40*np.exp(-((top-.075-.07*np.sin(t*23))/.105)**2)*(.72+.28*np.cos(t*26)**2)+.07*np.cos(t*43+theta*1.7)**2
 if s['pattern']=='mottle':band=.16*np.maximum(0,broad)+.37*(.5+.5*np.cos(t*42+theta*2.5+broad*.42))**4*np.clip(top+1.25,.10,1.)
 if s['pattern']=='bars':band=.41*(.5+.5*np.sin(t*43+.65*np.cos(theta)+broad*.10))**4*np.clip(top+1.1,.12,1.)
 if s['pattern']=='subtle':band=.10*(.5+.5*np.cos(t*47+theta))**3+.08*np.maximum(0,broad)
 rows=theta/(2*np.pi)*24;cols=t*46+.5*(np.floor(rows)%2);u=cols%1;v=rows%1
 arc=.22+.66*(u-.5)**2;ring=np.exp(-((v-arc)/.063)**2);edge=np.exp(-((v-arc-.095)/.060)**2);mask=(1.-np.exp(-((t-.02)/.20)**2))*np.sin(np.pi*u)**.35;scale=ring*mask;edge*=mask;scale*=0.0 if s['pattern']=='smooth' else 1.;edge*=0.0 if s['pattern']=='smooth' else 1.
 c=c*(1.-band[...,None])*(.98+mott[...,None]*.035+broad[...,None]*.045)+scale[...,None]*22.-edge[...,None]*16.
 hmap=scale*.145-edge*.045+gaussian_filter(mott,.5)*.004;dy,dx=np.gradient(hmap);normal=np.dstack((-dx*15,-dy*15,np.ones_like(dx)));normal/=np.linalg.norm(normal,axis=-1,keepdims=True);return c,(normal*.5+.5)*255
def fintex(s):
 h,w=192,256;v,u=np.mgrid[0:h,0:w];v=v/h;u=u/w;rgb=np.array(s['fin'])[None,None,:]*(.67+.46*v[...,None]);rgb=np.broadcast_to(rgb,(h,w,3)).copy();rays=.5+.5*np.cos(u*2*np.pi*18);rgb+=rays[...,None]*22-v[...,None]*12;alpha=100+130*(1-v)**.65+23*rays;return np.dstack((rgb,alpha))
def body(g,s,mat):
 n,k=(34,24) if LOW else (76,56);v=[];uv=[];f=[]
 for i in range(n+1):
  t=i/n;rx,ry=profile(s,t)
  for j in range(k+1):
   a=j/k*2*np.pi;v.append([rx*np.cos(a),ry*np.sin(a),z(s,t)]);uv.append([t,j/k])
 for i in range(n):
  for j in range(k):
   a=i*(k+1)+j;b=a+k+1;f.extend([[a,b,a+1],[a+1,b,b+1]])
 for i,t in [(0,0),(n,1)]:
  c=len(v);v.append([0,0,z(s,t)]);uv.append([t,.5]);
  for j in range(k):a=i*(k+1)+j;f.append([c,a,a+1] if i==0 else [c,a+1,a])
 g.mesh('Body',v,f,mat,uv)
def sphere(g,name,center,scale,mat):
 v=[];f=[];n,k=(7,12) if LOW else (12,24)
 for i in range(n+1):
  ph=np.pi*i/n
  for j in range(k):
   a=2*np.pi*j/k;v.append(np.array(center)+np.array([np.sin(ph)*np.cos(a),np.cos(ph),np.sin(ph)*np.sin(a)])*scale)
 for i in range(n):
  for j in range(k):a=i*k+j;b=i*k+(j+1)%k;c=a+k;d=b+k;f.extend([[a,b,c],[b,d,c]])
 g.mesh(name,v,f,mat)
def tube(g,name,pts,r,mat):
 pts=np.asarray(pts);v=[];f=[];k=5 if LOW else 8
 for i,p in enumerate(pts):
  ab=pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)];ab/=max(np.linalg.norm(ab),1e-10);axis=np.cross(ab,[0,1,0]);
  if np.linalg.norm(axis)<.01:axis=np.cross(ab,[1,0,0])
  axis/=np.linalg.norm(axis);other=np.cross(ab,axis);rad=r*(1-.75*i/max(1,len(pts)-1))
  for j in range(k):a=j/k*2*np.pi;v.append(p+rad*(axis*np.cos(a)+other*np.sin(a)))
 for i in range(len(pts)-1):
  for j in range(k):a=i*k+j;b=i*k+(j+1)%k;c=a+k;d=b+k;f.extend([[a,b,c],[b,d,c]])
 g.mesh(name,v,f,mat)
def longfin(g,s,name,config,side,mat):
 a,b,amp=config;n=14 if LOW else 26;v=[];uv=[];f=[]
 for i in range(n+1):
  frac=i/n;t=a+(b-a)*frac;rx,ry=profile(s,t);base=side*ry*.92;env=np.sin(np.pi*frac)**.50;tooth=(.96+.04*(-1)**i) if s['pattern'] in ['bars','subtle','stripe'] else 1.;outer=base+side*amp*s['length']*env*tooth
  v.extend([[0.,base,z(s,t)],[0.,outer,z(s,t)-s['length']*.035*env]]);uv.extend([[frac,0],[frac,1]])
  if i<n:k=2*i;f.extend([[k,k+1,k+2],[k+1,k+3,k+2]])
 g.mesh(name,v,f,mat,uv)
def tail(g,s,mat):
 l=s['length'];n=14 if LOW else 24;v=[];f=[];uv=[];height=s['tail'][0]*l;start=z(s,1);depth=s['tail'][1];rounding=s['tail'][2]
 for i in range(n+1):a=(i/n-.5)*np.pi;v.extend([[0,np.sin(a)*height*.27,start],[0,np.sin(a)*height,start-l*(depth+rounding*np.cos(a))]]);uv.extend([[i/n,0],[i/n,1]])
 for i in range(n):k=2*i;f.extend([[k,k+1,k+2],[k+1,k+3,k+2]])
 g.mesh('Tail',v,f,mat,uv)
def pectoral(g,s,side,mat):
 l=s['length'];rx,ry=profile(s,.27);base=np.array([side*rx*.87,-ry*.06,z(s,.27)]);v=[base];uv=[[.5,0]];n=8 if LOW else 14
 for i in range(n+1):a=i/n*np.pi;v.append(base+np.array([side*(.035+.09*np.sin(a))*l,-.065*l*np.sin(a),( -.04-.185*np.sin(a)-.05*i/n)*l]));uv.append([i/n,1])
 f=[[0,i,i+1] for i in range(1,n+1)];g.mesh('Pectoral_'+str(side),v,f,mat,uv)
def build(name,s,seed):
 g=GLB();tex,nor=bodytex(s,seed);bodymat=g.material('Skin and scales',rough=.37,metal=.035,tex=tex,normal=nor);finmat=g.material('Fin membranes',rough=.55,tex=fintex(s),blend=True);dark=g.material('Gill and mouth',(.075,.065,.05,1),.58);feelmat=g.material('Fin rays and barbels',(.28,.27,.18,1),.58);iris=g.material('Iris',(.24,.19,.075,1),.27,0.);pupil=g.material('Pupil',(.015,.017,.016,1),.14);body(g,s,bodymat);longfin(g,s,'Dorsal',s['dorsal'],1,finmat);longfin(g,s,'Anal',s['anal'],-1,finmat);tail(g,s,finmat)
 l=s['length'];t=.15 if name in ('gabus','lele') else .14;rx,ry=profile(s,t)
 for side in [-1,1]:
  pectoral(g,s,side,finmat);p=np.array([side*rx*.95,ry*.28,z(s,t)]);r=l*s['eye'];sphere(g,'Eye iris '+str(side),p,[r*.48,r,r],iris);sphere(g,'Eye pupil '+str(side),p+np.array([side*r*.39,0,.0007]),[r*.36,r*.72,r*.72],pupil)
  pts=[]
  for i in range(12):a=i/11*np.pi;tt=.22+.047*np.sin(a);xx,yy=profile(s,tt);p_y=yy*.72*np.cos(a);pts.append([side*xx*np.sqrt(max(0.,1-(p_y/yy)**2))*1.02,p_y,z(s,tt)])
  tube(g,'Gill '+str(side),pts,l*.00075,dark)
  if s.get('feelers'):
   rx,ry=profile(s,.41);pts=[[side*rx*.45,-ry*.90,z(s,.41)],[side*l*.04,-l*.18,z(s,.58)],[side*l*.055,-l*.20,z(s,.76)],[side*l*.045,-l*.17,z(s,1.)-.055*l]];tube(g,'Pelvic feeler '+str(side),pts,l*.0031,feelmat)
  if s.get('barbels'):
   for j in range(4):
    pts=[[side*l*.036,-l*(.01+.018*j),z(s,.04)],[side*l*(.08+.014*j),-l*(.035+.018*j),z(s,.14)],[side*l*(.20+.019*j),-l*(.06+.025*j),z(s,.35-.035*j)]];tube(g,'Barbel '+str(side)+' '+str(j),pts,l*.0028,feelmat)
 # Natural lateral mouth seam bends from rounded snout to jaw corner;
 # flat-headed gabus/lele have much wider jaw than compressed gouramis.
 mouth_end=.115 if name in ('gabus','lele') else .048
 for side in [-1,1]:
  pts=[]
  for t2 in np.linspace(.006,mouth_end,20):
   xx,yy=profile(s,t2);q=t2/mouth_end;py=-yy*(.14+.20*q);px=side*xx*np.sqrt(max(0.,1-(py/max(yy,.00001))**2))*1.008;pts.append([px,py,z(s,t2)])
  tube(g,'Jaw seam '+str(side),pts,l*.0012,dark)
 f=OUT/(name+('-lod1' if LOW else '')+'.glb');hashv=g.save(f);return {'id':name,'file':f.name,'sha256':hashv,'bytes':f.stat().st_size,'nominal_length_m':l,'morphology_reference':s['source'],'license':'Original ELY Farm geometry/textures, no external scan','visual_status':'candidate pending native render; morphology-inspired species representation, not taxonomic calibration'}
entries=[]
for i,(name,s) in enumerate(SPECS.items()):
 LOW=False;high=build(name,s,22031+i);LOW=True;low=build(name,s,22031+i);high.update({'lod_file':low['file'],'lod_sha256':low['sha256'],'lod_bytes':low['bytes']});entries.append(high);print('A52_FISH',name,high['bytes'],low['bytes'],flush=True)
(OUT/'manifest.json').write_text(json.dumps({'entries':entries},indent=2)+'\n',encoding='utf-8')
