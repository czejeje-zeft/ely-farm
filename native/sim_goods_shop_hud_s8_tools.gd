extends "res://sim_goods_shop_hud_s4r2.gd"
## Candidate shop destination adapter. Generic Tools transfers/sales are
## disabled until an explicit per-UID sale/dispatch flow exists. Non-tools
## keep the exact authoritative original shop implementation.
const Custody=preload("res://tool_custody_s8.gd")
var tool_custody:Custody
var last_tool_purchase:Dictionary={}
func bind_tool_custody(c:Custody)->bool:
 if not is_instance_valid(c):return false
 if is_instance_valid(goods) and c.goods!=goods:return false
 tool_custody=c;return true
func is_tool(item:String)->bool:return str(goods.catalog.get(item,{}).get("category",""))=="Tools"
func tool_reason(item:String)->String:
 if not Custody.supported(item):return "Unavailable: no verified physical asset"
 if not is_instance_valid(tool_custody) or tool_custody.goods!=goods:return "Tool custody unavailable"
 if mode!="buy":return "Issue/return at the actual tool store; remote transfer/sale disabled"
 if to_zone()!=Custody.STORE:return "Deliver purchased tools to Tool storage"
 return ""
func maximum(item:String)->int:
 if is_tool(item):
  if not tool_reason(item).is_empty():return 0
  return mini(super.maximum(item),Custody.MAX_PURCHASE_UNITS)
 return super.maximum(item)
func quote(item:String,count:int)->Dictionary:
 if is_tool(item):
  var reason:=tool_reason(item)
  if not reason.is_empty():return {"ok":false,"reason":reason}
 return super.quote(item,count)
func update_quote()->void:
 super.update_quote()
 if not selected.is_empty() and is_tool(selected) and is_instance_valid(quote_label):
  var reason:=tool_reason(selected)
  if not reason.is_empty():quote_label.text+="\n"+reason
  else:quote_label.text+="\nDeliver to tool store; collect by individual UID at the physical shelf."
func execute_selected()->void:
 if selected.is_empty() or not is_tool(selected):super.execute_selected();return
 if busy or not modal.visible or qty<=0:return
 if operation_guard.is_valid() and not bool(operation_guard.call()):feedback.text="Station unavailable.";return
 if shown_revision!=goods.transactions.size():feedback.text="Stock changed. Review current quantities.";refresh_rows();return
 var preview:Dictionary=quote(selected,qty)
 if not preview.ok:rejected_actions+=1;feedback.text=str(preview.reason);refresh_rows();return
 busy=true;var item:=selected;var n:=qty;var id:=transaction_id();var expected:int=int(preview.total_idr)
 last_tool_purchase=tool_custody.purchase(id,item,n);busy=false
 if last_tool_purchase.ok:
  result=last_tool_purchase.canonical_receipt;assert(int(result.details.total_idr)==expected);actual_actions+=1;feedback.text="Delivered to tool store • "+amount(item,n)
 else:
  result=last_tool_purchase;rejected_actions+=1;feedback.text=str(result.get("reason","Tool purchase rejected"))
 qty=0;refresh_rows()
