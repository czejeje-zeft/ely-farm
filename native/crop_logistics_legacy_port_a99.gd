extends "res://crop_logistics_station_s4.gd"
class_name CropLogisticsLegacyPortA99
## Candidate: re-use the actual source button body, transform and visible meshes.
var source_port:EstateInteractable
var body_source:StaticBody3D
var display_source:Label3D
var last_revision:int=-1
func bind_source(source:EstateInteractable)->bool:
 source_port=source
 for child in source.get_children():
  if child is StaticBody3D and child.is_in_group("estate_interactable"):body_source=child;break
 if source is FeedBankA19Port:display_source=source.display
 elif source is ForageA20Port:display_source=source.panel
 return is_instance_valid(body_source) and is_instance_valid(display_source)
func _ready()->void:
 # Existing port's child body and original visual mesh move together. No new
 # collider at a guessed position, no hidden overlap. Source label stays on panel.
 assert(is_instance_valid(body_source))
 var transform_before:Transform3D=body_source.global_transform
 body_source.reparent(self,true)
 assert(body_source.global_transform.is_equal_approx(transform_before))
 body_source.collision_layer=1;body_source.add_to_group("estate_interactable")
 refresh_panel()
func _process(_dt:float)->void:
 var rev:int=ledger().transactions.size()
 if rev!=last_revision:refresh_panel()
func refresh_panel()->void:
 if not is_instance_valid(display_source):return
 last_revision=ledger().transactions.size()
 match role:
  "seedbank":display_source.text="SEED\n%.2f kg"%(float(ledger().stock("seedbank","maize_grain_seed"))/1000.)
  "dispatch":display_source.text="DISPATCH\n%.2f kg"%(float(ledger().stock("farm","maize_grain"))/1000.)
  "feedbank":display_source.text="FORAGE IN\n%.2f kg"%(float(ledger().stock("feedbank","maize_stover"))/1000.)
 display_source.modulate=Color("#dcebd9")
