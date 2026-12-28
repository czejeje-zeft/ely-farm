extends EstateGeometryA31
class_name EstateGeometryA33
var greenhouse_bays:Array[GreenhouseA33Builder]=[]
var greenhouse_replacement:Dictionary={}
func replace_imported_greenhouse()->Dictionary:
 var replacement:=EstateProxyReplacementA32.new(Rect2(69.65,74.65,40.7,25.7))
 replacement.apply(roots["greenhouse"],read_data(WM+"models/greenhouse-instances.json"))
 assert(replacement.cleared_instances==8624 and replacement.retained_instances==0 and replacement.cleared_triangles>0,"all four canonical bays must be replaced")
 return replacement.audit()
func build(progress:Callable)->void:
 await super.build(progress)
 greenhouse_replacement=replace_imported_greenhouse()
 for bay in range(4):
  var gh:=GreenhouseA33Builder.new();gh.estate_mode=true;gh.bay_index=bay;gh.name="GreenhouseBay%02d"%(bay+1)
  gh.position=v(75.+10.*bay,87.5,.04);add_child(gh)
  gh.build(DisplayServer.get_name()!="headless");greenhouse_bays.append(gh)
  await get_tree().process_frame
 print("A33_FOUR_BAYS_REPLACED ",greenhouse_replacement)
