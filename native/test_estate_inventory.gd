extends SceneTree
func _initialize()->void:
	var inv:=EstateInventory.new()
	for i in range(10):
		assert(inv.register_item("tool-%02d"%i,"watering_can_metal_01",Vector3(0,0,0)))
	assert(not inv.register_item("tool-00","other",Vector3.ZERO))
	assert(not inv.pickup("tool-00",Vector3(100,0,0)))
	for i in range(8):assert(inv.pickup("tool-%02d"%i,Vector3.ZERO))
	assert(inv.slots().size()==8)
	assert(not inv.pickup("tool-08",Vector3.ZERO))
	assert(not inv.pickup("tool-00",Vector3.ZERO))
	assert(not inv.equip("tool-09"))
	assert(inv.equip("tool-00"))
	var snapshot:=inv.state()
	assert(inv.drop("tool-00",Vector3(1,0,2)) and inv.equipped=="")
	assert(inv.slots().size()==7 and inv.world_position("tool-00")==Vector3(1,0,2))
	assert(inv.pickup("tool-08",Vector3.ZERO) and inv.slots().size()==8)
	var invalid:=snapshot.duplicate(true)
	invalid["items"]["tool-00"]["kind"]="forged"
	assert(not inv.restore(invalid) and inv.slots().has("tool-08"))
	invalid=snapshot.duplicate(true)
	invalid["items"]["tool-09"]["location"]="inventory"
	assert(not inv.restore(invalid))
	assert(inv.restore(JSON.parse_string(JSON.stringify(snapshot))))
	assert(inv.equipped=="tool-00" and inv.slots().size()==8)
	assert(inv.unequip() and inv.equipped=="")
	print("INVENTORY_CONSERVATION_OK unique registered=10 capacity=8; distance, duplicate, invalid equip, forged save, overflow save, drop and JSON restoration verified")
	quit()
