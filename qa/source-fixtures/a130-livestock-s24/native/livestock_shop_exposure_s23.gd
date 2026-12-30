extends RefCounted
class_name LivestockShopExposureS23
const Schema=preload("res://sim_livestock_schema_s5.gd")
## Adds only the already-existing collection holding to the merchant dispatch
## and storage tabs; no buying destination or remote stock transfer is added.
static func install(shop:SimGoodsShopHudS4,goods:SimGoodsLedgerS4)->bool:
 if not is_instance_valid(shop) or not is_instance_valid(goods) or shop.goods!=goods:return false
 var zone:String=Schema.OUTPUT_ZONE
 if not goods.zones.has(zone) or goods._private_zone(zone) or shop.shop_zone==zone:return false
 for sp in Schema.EGG_PROFILES:
  if not goods.catalog.has(Schema.egg_item(sp)):return false
 if zone in shop.delivery_destinations:return false
 if not zone in shop.public_zones:shop.public_zones.append(zone)
 if not zone in shop.sale_sources:shop.sale_sources.append(zone)
 if shop.modal.visible:shop.refresh_rows()
 return true
