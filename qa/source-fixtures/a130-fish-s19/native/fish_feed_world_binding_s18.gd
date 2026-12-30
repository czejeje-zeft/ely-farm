extends RefCounted
class_name FishFeedWorldBindingS18
## Bind the original five A52 feed ports, not fabricated parallel nodes.
var authority:FishFeedAuthorityS18
func install(g:SimGoodsLedgerS4,c:SimWorldClockS0,school:FishA52School,stations:Dictionary,guard:Callable)->bool:
 if authority!=null or not is_instance_valid(school) or school.cells.size()!=5 or stations.size()!=5 or not guard.is_valid():return false
 if school.feed_stock_g!=school.initial_feed_g or school.consumed_g!=0 or not school.valid():return false
 var a:=FishFeedAuthorityS18.new()
 if not a.bind(g,c):return false
 # Prevalidate the complete exact source set before modifying ports.
 for id in FishFeedAuthorityS18.PROFILES:
  if not school.cells.has(id) or not stations.has(id) or not stations[id] is FishFeedA52:return false
  var f:FishFeedA52=stations[id]
  if f.species!=id or f.school!=school or f.canonical_s18!=null or int(school.cells[id].count)!=12:return false
  var center:Vector2=(school.cells[id].rect as Rect2).get_center()
  var expected:=Vector3(3.75-200.,.04,center.y-125.) if school.cells[id].edge=="west" else Vector3(center.x-200.,.04,3.75-125.)
  if f.global_position.distance_to(expected)>.005:return false
 for id in FishFeedAuthorityS18.PROFILES:
  if not stations[id].bind_canonical_s18(a,guard):return false
 authority=a;return true
func save_safe()->bool:return authority!=null and not authority.growth_report(true).is_empty()
