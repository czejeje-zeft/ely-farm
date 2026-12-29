extends RefCounted
class_name CropRowOwnershipS9
## Source-ordinal reservation, not land area. Exact revision07 render geometry.
const SITES_SHA="829f37c442d66de2b8ccee8af3864e4597e920141636f81b194b5d21bdf889a8"
var field:CropFieldA47
var sites:Array=[]
var groups:Array=[]
var reserved:Dictionary={}
var by_id:Dictionary={}
func key(row:Dictionary)->String:
 var p:Vector3=row.point
 return str(row.model)+":"+str(roundi(p.x*10000.))+":"+str(roundi(p.z*10000.))+":"+str(row.points)
func build(source:CropFieldA47,prior_maize_row:Dictionary={})->bool:
 if not is_instance_valid(source) or FileAccess.get_sha256("res://assets/generated/world/crop-sites.json")!=SITES_SHA:return false
 var content=JSON.parse_string(FileAccess.get_file_as_string("res://assets/generated/world/crop-sites.json"))
 if not content is Array or content.size()!=14805:return false
 field=source;sites=content;groups=[];reserved={};by_id={}
 var actual:Dictionary={}
 for row in field.rows:
  var k:=key(row)
  if actual.has(k):return false
  actual[k]=row
 if not prior_maize_row.is_empty():
  var old_key:=key(prior_maize_row)
  if actual.has(old_key) or int(prior_maize_row.get("points",0))!=2:return false
  actual[old_key]=prior_maize_row
 var maize:Dictionary={}
 for i in range(sites.size()):
  var p:Array=sites[i];var kind:String=p[2];var x:float=p[0];var z:float=p[1]
  if kind=="feedcrop":
   var zkey:=roundi(z/2.)
   if not maize.has(zkey):maize[zkey]=[]
   maize[zkey].append(i)
  elif kind in ["grass","solarforage","sela_feed","pumpkin"]:
   var model:String="young-pumpkin-vine" if kind=="pumpkin" else "meadow-grass-patch"
   var scale:=Vector3.ONE if kind=="pumpkin" else Vector3(1.72,.56 if kind=="solarforage" else .90,1.72)
   if not bind(actual,{"model":model,"point":Vector3(x-200.,.05,z-125.),"scale":scale,"yaw":p[4],"points":1},[i]):return false
 for k in maize:
  var ids:Array=maize[k];ids.sort_custom(func(a,b):return float(sites[a][0])<float(sites[b][0]));var i:int=0
  while i<ids.size():
   var a:Array=sites[ids[i]];var paired:bool=i+1<ids.size() and absf(float(sites[ids[i+1]][0])-float(a[0])-2.)<.45
   var b:Array=sites[ids[i+1]] if paired else a
   var x:float=(a[0]+b[0])*.5;var z:float=(a[1]+b[1])*.5
   var model:String="young-corn-row" if x<44. and z<36. else "dry-corn-row" if x>310. and z<24. else "corn-row"
   if not bind(actual,{"model":model,"point":Vector3(x-200.,.05,z-125.),"scale":Vector3(1. if paired else .5,1.,1.),"yaw":0.,"points":2 if paired else 1},[ids[i],ids[i+1]] if paired else [ids[i]]):return false
   i+=2 if paired else 1
 if not actual.is_empty() or by_id.size()!=field.source_count:return false
 if prior_maize_row.is_empty():return groups.size()==field.rows.size()
 if groups.size()!=field.rows.size()+1:return false
 var selected:=ids_in(Rect2(157.,117.,4.,2.),"feedcrop")
 if selected.size()!=2 or not by_id.has(selected[0]) or by_id[selected[0]].row!=prior_maize_row:return false
 return reserve("canonical-maize-cell",selected).get("ok",false)
func bind(actual:Dictionary,expected:Dictionary,ids:Array)->bool:
 var k:=key(expected)
 if not actual.has(k):return false
 var row:Dictionary=actual[k]
 if row.model!=expected.model or not row.point.is_equal_approx(expected.point) or not row.scale.is_equal_approx(expected.scale) or absf(float(row.yaw)-float(expected.yaw))>.00001 or int(row.points)!=ids.size():return false
 var g:Dictionary={"row":row,"ids":ids.duplicate()}
 groups.append(g);actual.erase(k)
 for id in ids:
  if by_id.has(id):return false
  by_id[id]=g
 return true
func ids_in(rect:Rect2,category:String)->Array:
 var ids:Array=[]
 for i in range(sites.size()):
  var p:Array=sites[i]
  if p[2]==category and rect.has_point(Vector2(p[0],p[1])):ids.append(i)
 return ids
func inspect(ids:Array)->Dictionary:
 if ids.is_empty():return {"ok":false}
 var selected:Dictionary={}
 for id in ids:
  if not by_id.has(id) or selected.has(id) or reserved.has(id):return {"ok":false}
  selected[id]=true
 var whole:int=0;var partial:int=0;var outside:Array=[]
 for g in groups:
  var n:int=0
  for id in g.ids:
   if selected.has(id):n+=1
  if n==0:continue
  if n==g.ids.size():whole+=1
  else:
   partial+=1
   for id in g.ids:
    if not selected.has(id):outside.append(id)
 return {"ok":true,"selected_count":selected.size(),"whole_rows":whole,"partial_rows":partial,"outside_ids":outside}
func reserve(owner:String,ids:Array,allow_split:bool=false)->Dictionary:
 if owner.is_empty():return {"ok":false}
 var review:=inspect(ids)
 if not review.get("ok",false) or (int(review.partial_rows)>0 and not allow_split):return {"ok":false,"reason":"partial ownership requires explicit source split"}
 var selected:Dictionary={}
 for id in ids:selected[id]=true
 var next:Array=[]
 var new_groups:Array=[]
 var new_by_id:Dictionary={}
 var deltas:Array=[]
 for group in groups:
  var remain:Array=[]
  for id in group.ids:
   if not selected.has(id):remain.append(id)
  if remain.size()==group.ids.size():
   next.append(group.row);new_groups.append(group)
   for id in remain:new_by_id[id]=group
  elif remain.size()==1:
   # Exact original A47 unpaired single-row convention; same model chosen
   # by original row, same unselected source ordinal. Geometry bounds change.
   var p:Array=sites[remain[0]]
   var row:Dictionary=group.row.duplicate(true)
   row.point=Vector3(p[0]-200.,.05,p[1]-125.);row.scale=Vector3(.5,1.,1.);row.points=1
   var replacement:Dictionary={"row":row,"ids":remain}
   next.append(row);new_groups.append(replacement);new_by_id[remain[0]]=replacement
   deltas.append({"outside_source_id":remain[0],"point":p.duplicate(true),"previous_group":group.ids.duplicate()})
  elif remain.size()!=0:return {"ok":false,"reason":"unsupported multi-point group"}
 var sum:int=0
 for row in next:sum+=int(row.points)
 if sum+reserved.size()+selected.size()!=field.source_count:return {"ok":false,"reason":"source conservation failure"}
 for id in selected:reserved[id]=owner
 groups=new_groups;by_id=new_by_id;field.rows=next;field.spatial={}
 for row in field.rows:
  var p:Vector3=row.point;var cell:=Vector2i(floori(p.x/20.),floori(p.z/20.))
  if not field.spatial.has(cell):field.spatial[cell]=[]
  field.spatial[cell].append(row)
 if field.rendered:field.refresh()
 review["remaining_source_count"]=sum;review["reserved_total"]=reserved.size();review["outside_split_rows"]=deltas
 return review
