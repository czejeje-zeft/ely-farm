"""Detailed production buildings and working equipment at Rev07 coordinates."""
import os
from pathlib import Path
path=Path(__file__).with_name('arch_v5.py')
src=path.read_text();exec(src[:src.index('# Global continuous ground')]);MODE='farm'
# Real-world industrial PBR materials.
steel=mat('Structural galvanised steel',(.58,.62,.59),.37,.54)
metalroof=mat('Grey corrugated steel roof',(.36,.40,.39),.42,.48)
metalwall=mat('Warm galvanized ribbed wall',(.57,.59,.55),.59,.26)
barnwood=mat('Weathered shed timber',(.50,.37,.23),.84,tex='textures/oak_diff.jpg',repeat=.7,normal='textures/oak_nor_gl.jpg')
grout=mat('Utility concrete slab',(.46,.45,.41),.8,tex='textures/gravel_diff.jpg',repeat=.62,normal='textures/gravel_nor_gl.jpg')
rust=mat('Weathered metal hardware',(.20,.22,.20),.59,.31)
black=mat('Agricultural rubber',(.027,.031,.029),.88)
tarp=mat('Sealed black silage polyethylene',(.026,.031,.024),.38)
hay=mat('Dry crop straw',(.60,.43,.17),.95,tex='textures/grass_diff.jpg',repeat=2.0,normal='textures/grass_nor_gl.jpg')
wiremat=mat('Fence wire galvanised',(.31,.35,.32),.31,.64)
pondmat=mat('Natural pond water',(.073,.145,.113),.19,trans=.32,ior=1.333)
feedmat=mat('Grain warm brown',(.48,.30,.10),.96)
white=mat('Feed sack natural jute',(.69,.65,.49),.85)
blue=mat('Food-grade polyethylene tank',(.055,.19,.31),.48)
def framed_panel(x,z,w,d,h,y,ma=metalwall):
 box('Ribbed panel wall',x,z,w,d,h,y,ma,b=.006)
 # Material seams are modelled at human scale instead of huge plain walls.
 if w>d:
  for i in range(1,int(w/.32)):
   box('Vertical wall seam',x+i*.32,z-.015,.025,.027,h,y,rust,b=.002)
 else:
  for i in range(1,int(d/.32)):
   box('Vertical wall seam',x-.015,z+i*.32,.027,.025,h,y,rust,b=.002)
def shed(name,x,z,w,d,h,kind='closed',roof=metalroof):
 floor=.24; e=h+floor; ridge=e+w*.17
 box(name+' concrete floor',x,z,w,d,.23,.02,grout,b=.02)
 if kind=='closed':
  # Entrance on z+d with authentic rolling door guides, lower concrete plinth and vent rows.
  for (xx,zz,ww,dd) in [(x,z,w,.18),(x,z,.18,d),(x+w-.18,z,.18,d),(x,z+d-.18,w*.25,.18),(x+w*.75,z+d-.18,w*.25,.18)]:
   box('Concrete wall lower skirt',xx,zz,ww,dd,.58,floor,concrete,b=.012);framed_panel(xx,zz,ww,dd,h-.58,floor+.58)
  if h>3:
   dw=w*.5;dx=x+w*.25;dh=h*.71
   box('Closed ribbed rolling shutter',dx,z+d-.12,dw,.10,dh,.26,rust,b=.007)
   for k in range(int(dh/.15)):box('Shutter horizontal folded rib',dx+.04,z+d-.004,dw-.08,.03,.022,.29+k*.15,steel,b=.003)
   for xx in [dx-.10,dx+dw]:box('Door steel jamb',xx,z+d-.05,.10,.16,dh+.16,.25,dark,b=.003)
   box('Door top roll-up housing',dx-.10,z+d-.06,dw+.20,.2,.26,.28+dh,metalwall,b=.01)
   box('Above shutter sheet',dx,z+d-.18,dw,.18,h-dh-.04,.29+dh,metalwall,b=.005)
  else:box('Small insulated service door',x+w*.40,z+d-.12,w*.20,.09,h*.77,.25,rust,b=.008)
  for zz in [z+1.3+i*3.3 for i in range(int((d-1.6)/3.3))]:
   box('Side ventilation louver backing',x-.035,zz,.045,1.04,.55,e-.88,dark,b=.005)
   for i in range(6):box('Rainproof vent slats',x-.075,zz,.055,1.04,.038,e-.87+i*.085,steel,b=.002)
 else:
  # Airy tropical animal housing and robust lower wall only.
  for xx in [x+.12,x+w-.22]:
   for zz in [z+.18+i*2.75 for i in range(int((d-.3)/2.75)+1)]:
    box('Open barn steel column',xx,zz,.13,.13,h,floor,steel,b=.009)
    box('Column base plate',xx-.04,zz-.04,.21,.21,.055,floor,steel,b=.004)
   box('Low ventilated concrete knee wall',xx,z,.13,d,.58,floor,concrete,b=.012)
   for yy in [1.08,1.62]:beam('Open side steel rail',(xx+.065,z,yy),(xx+.065,z+d,yy),.042,.04,steel)
   if kind in ('poultry','duck'):
    for i in range(13):beam('Protective side mesh fine vertical wires',(xx+.05,z+i*d/12,.85),(xx+.05,z+i*d/12,e-.15),.012,.012,wiremat)
  # back rain and wind shield, front entry remains open.
  box('Back low solid wall',x,z,w,.16,h*.56,floor,metalwall,b=.008)
  if kind=='cow':
   # central feeding passage and stall rail, real feed trough and water trough.
   box('Feed trough concrete side',x+.78,z+.62,.33,d-1.3,.53,floor,concrete,b=.02)
   box('Trough bottom',x+1.05,z+.62,.65,d-1.3,.16,floor,grout,b=.012)
   box('Fresh feed in trough',x+1.11,z+.72,.56,d-1.5,.055,floor+.18,hay,b=.008)
   for zz in [z+1.1+i*1.5 for i in range(int((d-1.5)/1.5))]:
    beam('Stall division horizontal',(x+1.7,zz,1.1),(x+4.1,zz,1.1),.06,.06,steel)
    beam('Stall leg posts',(x+4.1,zz,.24),(x+4.1,zz,1.30),.07,.07,steel)
  elif kind=='sheep':
   for zz in [z+1.0,z+d-.95]:beam('Sheep slatted interior railing',(x+.25,zz,1.02),(x+w-.25,zz,1.02),.075,.075,barnwood)
   for i in range(18):box('Raised sheep floor slat',x+.2,z+.3+i*(d-.6)/18,w-.4,(d-.6)/18-.027,.05,.36,barnwood,b=.003)
  else:
   for zz in [z+1.0,z+d*.5,z+d-1.0]:
    cylinder('Hanging poultry feeder body',x+w*.5,zz,.23,.3,.42,white,vertices=20);cylinder('Feeder tray',x+w*.5,zz,.33,.065,.36,feedmat,vertices=20)
    beam('Feeder suspension cable',(x+w*.5,zz,.72),(x+w*.5,zz,e-.22),.018,.018,steel)
   if kind=='poultry':
    for i in range(int(d/.48)):
     zz=z+.28+i*.45;box('Wooden nest box frame',x+.35,zz,.38,.39,.36,.42,barnwood,b=.007)
     box('Dark nest entrance',x+.70,zz+.035,.025,.32,.25,.45,dark,b=.004)
 # Metal roof portal and real purlins/gutters.
 left=x-.72;right=x+w+.72;mid=x+w/2;zz0=z-.62;zz1=z+d+.62
 for xa,xb,ha,hb in [(left,mid,e,ridge),(mid,right,ridge,e)]:
  r=mesh('Sheet metal roofing',[(xa,zz0,ha),(xb,zz0,hb),(xb,zz1,hb),(xa,zz1,ha)],[(0,1,2,3)],roof)
  solid=r.modifiers.new('Metal sheet thickness','SOLIDIFY');solid.thickness=.035
  for k in range(int((zz1-zz0)/.52)):
   zz=zz0+k*.52;beam('Sheet metal raised seam',(xa,zz,ha+.026),(xb,zz,hb+.026),.03,.025,roof)
  for zz in [z+i*2.8 for i in range(int(d/2.8)+1)]+[z+d]:
   beam('Roof steel rafter',(xa,zz,ha-.10),(xb,zz,hb-.10),.09,.09,steel)
  beam('Eaves gutter',(xa,zz0,ha-.04),(xa,zz1,ha-.04),.13,.075,steel)
  for zz in [zz0,zz1]:beam('Gable flashing',(xa,zz,ha),(xb,zz,hb),.10,.075,steel)
 beam('Roof capped ridge',(mid,zz0,ridge+.02),(mid,zz1,ridge+.02),.145,.09,roof)
 if kind=='closed':
  for zz in [z+.02,z+d-.02]:
   mesh('Gable profiled metal fill',[(x,zz,e),(x+w,zz,e),(mid,zz,ridge)],[(0,1,2)],metalwall)
 else:
  for zz in [z+.08+i*2.8 for i in range(int(d/2.8)+1)]:
   beam('Open roof truss tie',(x+.12,zz,e-.07),(x+w-.12,zz,e-.07),.08,.085,steel)
   beam('Truss vertical',(mid,zz,e-.07),(mid,zz,ridge-.09),.06,.065,steel)
 for xx in [left,right]:cylinder('Gutter downspout',xx+(.08 if xx==left else -.08),z+d+.35,.064,e-.12,.12,steel,vertices=12)
# Farm structures: sizes and placement remain exactly from the approved conceptual plan.
shed('Grain bank',175,132,10,20,4.9);shed('Dry straw and hay',185,132,15,20,5.6,'open')
# Stacks of real baled straw inside open-sided hay barn, invisible from arbitrary orbit only when roof occludes.
for i in range(3):
 for j in range(8):
  for k in range(3):
   x=188.0+i*2.3;z=133.2+j*2.1
   box('Stored rectangular straw bale',x,z,1.60,1.18,.69,.30+k*.70,hay,b=.06)
   for q in [.37,1.18]:box('Baler string',x+q,z-.006,.024,1.19,.70,.30+k*.70,black,b=.004)
# Modular sealed silage real concrete sides, wrinkled tarp and tires
for x in [201,208,214]:
 for z in [134,140,146]:
  box('Silage floor',x,z,5,4,.16,.025,grout,b=.02)
  for xx,zz,w,d in [(x,z,.17,4),(x+4.83,z,.17,4),(x,z,5,.17)]:box('Silage bunker retaining panel',xx,zz,w,d,.86,.18,concrete,b=.035)
  v=[];uv=[];f=[];nx=25;nz=20
  for j in range(nz+1):
   t=j/nz
   for i in range(nx+1):
    u=i/nx;y=.36+.69*max(0,sin(pi*u))**.28*max(0,sin(pi*t))**.22+.022*sin(i*7.4+j*2.1)+.019*sin(j*3.2+i*.8);v.append((x+.18+u*4.64,z+.18+t*3.66,y));uv.append((u,t))
  for j in range(nz):
   for i in range(nx):a=j*(nx+1)+i;f.append((a,a+1,a+nx+2,a+nx+1))
  mesh('Wrinkled sealed silage tarp',v,f,tarp,smooth=True,uvs=uv)
  for i in range(4):
   for j in range(3):
    xx=x+.63+i*1.19;zz=z+.61+j*1.36;u=(xx-x-.18)/4.64;t=(zz-z-.18)/3.66;y=.36+.69*sin(pi*u)**.28*sin(pi*t)**.22+.045
    # torus tire ring rather than a black dot
    if 'tire_data' not in globals():
     vv=[];ff=[];nr=20;ns=10
     for a in range(nr):
      ang=a*2*pi/nr
      for b in range(ns):
       phi=b*2*pi/ns;r=.19+.05*cos(phi);vv.append((r*cos(ang),r*sin(ang),.05*sin(phi)))
     for a in range(nr):
      for b in range(ns):ff.append((a*ns+b,a*ns+(b+1)%ns,((a+1)%nr)*ns+(b+1)%ns,((a+1)%nr)*ns+b))
     tire_data=bpy.data.meshes.new('Actual rubber tyre weight');tire_data.from_pydata(vv,[],ff);tire_data.materials.append(black)
     for poly in tire_data.polygons:poly.use_smooth=True
    o=bpy.data.objects.new('Rubber tyre weight',tire_data);arch.objects.link(o);o.location=point(xx,zz,y)
# Grain drying floor and strips (not more farm area).
box('Grain drying concrete surface',175,152,30,10,.09,.04,grout)
for i in range(5):
 for j in range(2):
  xx=178+i*4.8;zz=154+j*3
  box('Spread straw/rice drying layer',xx,zz,3.8,2.7,.035,.145,hay,b=.008)
# workshop / feed mill / protein buildings
for args in [('Vehicle equipment garage',322,27,12,20,4.5,'closed'),('Farm workshop',336,27,10,12,4.2,'closed'),('Feed mill',302,27,10,12,4,'closed'),('Feed dryer',314,27,5,12,3.5,'closed'),('BSF unit',276,27,6,10,3.1,'closed'),('Mealworm shed',284,27,4,6,3,'closed'),('Protein dryer',290,27,8,8,3.2,'closed'),('Packing/cold store',147,82,16,20,4.4,'closed'),('Compost receiving roof',97,222,12,12,3.4,'open')]:shed(*args)
# Metal workbench and loading pallets outdoors of workshop.
box('Service inspection apron',347,27,11,10,.12,.02,grout)
for i in range(5):
 box('Stacked wooden equipment pallet',348+i*1.45,36.05,1.05,.76,.13,.16,barnwood,b=.013)
# aquatic protein beds, water + green plants on surface.
aquatic=mat('Azolla & duckweed stippled green',(.17,.37,.11),.75,tex='textures/lawn_v5_diff.jpg',repeat=2.2,normal='textures/lawn_v5_normal.jpg')
for z in [39,42,45,48]:
 for x in [276,288]:
  box('Aquatic culture tub floor',x,z,10,2,.12,.05,concrete)
  for xx,zz,w,d in [(x,z,.10,2),(x+9.9,z,.10,2),(x,z,10,.10),(x,z+1.9,10,.10)]:box('Tub wall',xx,zz,w,d,.32,.10,grout,b=.012)
  box('Aquatic green plant cover',x+.11,z+.11,9.78,1.78,.025,.37,aquatic,b=.003)
# Livestock facilities, disease isolation and calf/lamb rooms
for args in [('Open airy dairy barn',137,177,14,20,4.2,'cow'),('Milking parlour',151,177,8,8,3.2,'closed'),('Calving room',151,187,6,6,2.4,'open'),('Dorper sheep barn',187,182,10,12,3.4,'sheep'),('Lambing room',198,182,6,6,2.3,'open'),('Laying hen house',267,137,10,6,2.6,'poultry'),('Turkey housing',242,190,5,3,2.25,'poultry'),('Duck night house',287,192,8,6,2.8,'duck'),('Goose night house',327,192,6,5,2.8,'duck'),('Isolation 1',352,173,7,7,2.8,'closed'),('Isolation 2',362,173,6,7,2.8,'closed')]:shed(*args)
# Two separate natural edged poultry water ponds, within original rectangular allocations.
for x,z,w,d in [(290,202,12,10),(330,203,10,8)]:
 poly=[(x+.35,z+.35),(x+w-.35,z+.35),(x+w-.35,z+d-.35),(x+.35,z+d-.35)]
 slab('Pond retaining natural earthen banks',[(x,z),(x+w,z),(x+w,z+d),(x,z+d)],.01,.20,soil,b=.08)
 slab('Actual reflective pond water',poly,.19,.205,pondmat,b=0)
 # Rounded small stones on the edge rather than a solid cyan rectangle.
 for i in range(24):
  a=i*2*pi/24;xx=x+w*.5+(w*.5-.16)*cos(a);zz=z+d*.5+(d*.5-.16)*sin(a)
  if abs(cos(a))>abs(sin(a)):xx=x+.2 if cos(a)<0 else x+w-.2
  else:zz=z+.2 if sin(a)<0 else z+d-.2
  sphere('Bank side small weathered stone',xx,zz,.28,(rng.uniform(.17,.32),rng.uniform(.16,.27),rng.uniform(.09,.14)),stonevar[i%5],arch)
# Clean water tank and wastewater treatment area.
box('Concrete cistern platform',243,132,15,14,.20,.05,grout);box('Clean water storage cistern',245,134,11,10,1.0,.25,concrete)
box('Maintenance platform',341,226,24,9,.19,.05,grout)
box('Constructed waste treatment basin',343,228,10,5,.65,.25,concrete)
box('Covered waste compost bay',111,222,12,12,.32,.05,soil)
# Solar modules: real cell texture grid from .jpg and proper elevated galvanized support.
solar=mat('Deep blue solar cell glass',(.12,.24,.39),.13,.37,tex='textures/solar_v5.jpg',uv=True,repeat=1)
frame=mat('Anodised solar aluminium edge',(.53,.55,.53),.34,.65)
for x in [352,360,368]:
 for z in range(74,116,7):
  for xx in [x+.45,x+3.55]:
   for zz in [z+.50,z+4.45]:
    box('Elevated solar rack steel column',xx-.055,zz-.055,.11,.11,2.9,.02,steel)
    box('Concrete footing',xx-.2,zz-.2,.40,.40,.16,.04,concrete)
   beam('Diagonal rack cross brace',(xx,z+.55,.36),(xx,z+4.45,2.92),.05,.05,steel)
  for zz in [z+.4,z+4.55]:beam('Solar rack cross member',(x+.2,zz,2.92),(x+3.9,zz,2.92),.10,.10,steel)
  for i in range(2):
   for j in range(3):
    xa=x+.02+i*2.03;xb=xa+1.98;za=z+.02+j*1.69;zb=za+1.64
    ha=3.27-.12*(za-z);hb=3.27-.12*(zb-z)
    mesh('Photovoltaic solar panel',[(xa,za,ha),(xb,za,ha),(xb,zb,hb),(xa,zb,hb)],[(0,1,2,3)],solar,arch,uvs=[(0,0),(1,0),(1,1),(0,1)])
    for a,b in [((xa,za,ha),(xb,za,ha)),((xa,zb,hb),(xb,zb,hb)),((xa,za,ha),(xa,zb,hb)),((xb,za,ha),(xb,zb,hb))]:beam('Aluminium panel edge',a,b,.032,.035,frame)
shed('Solar inverter service house',346,73,4,7,2.7,'closed')
# Separate fences are placed by original masterplan, preserve gates and labels in web renderer.

# Export with same batching recipe as architecture; this is the full farm structural model,
# animals are linked separately after asset licensing & mesh inspection.
os.environ['EXPORT_GLB']='1';os.environ['EXPORT_ONLY']='1'
chunk=src[src.index("if os.getenv('EXPORT_GLB')=='1':"):src.index("if not os.getenv('EXPORT_ONLY')")]
chunk=chunk.replace("('home-v5.glb' if MODE=='house' else 'greenhouse-v5.glb')","'farm-v5.glb'")
exec(chunk)
