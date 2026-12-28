extends RefCounted
## Decode a temporary CPU image only for the one-shot sourced crop palette.
## Never mutate the imported GPU texture, alpha coverage, sampler or geometry.
static func sample_texture(texture:Texture2D)->Dictionary:
 if texture==null:return {"ok":false,"reason":"Missing actual crop atlas texture"}
 return sample_image(texture.get_image())

static func sample_image(source:Image)->Dictionary:
 if source==null or source.is_empty():return {"ok":false,"reason":"Missing actual CPU crop atlas image"}
 var img:Image=source
 var was_compressed:bool=img.is_compressed()
 var original_format:int=img.get_format()
 if was_compressed:
  # Some imported GPU textures are BC3/ETC2 RGBA. Decode a temporary copy
  # only: never attempt a pixel read on compressed or failed decode data.
  img=source.duplicate() as Image
  var rc:int=img.decompress()
  if rc!=OK or img.is_empty() or img.is_compressed():
   return {"ok":false,"reason":"CPU crop atlas decode failed; imported format %d, error %d"%[original_format,rc]}
 var color_sum:=Vector3.ZERO;var count:int=0;var opaque:int=0
 for y in range(0,img.get_height(),8):
  for x in range(0,img.get_width(),8):
   var col:Color=img.get_pixel(x,y)
   if col.a>.8:
    opaque+=1
    if col.g>col.r*1.12 and col.g>col.b*1.2:
     color_sum+=Vector3(col.r,col.g,col.b);count+=1
 if count<=0:return {"ok":false,"reason":"Actual crop atlas contains no sampled opaque green pixels"}
 var sampled:Vector3=color_sum/float(count)
 return {"ok":true,"color":Color(sampled.x,sampled.y,sampled.z),"count":count,"opaque":opaque,"dimensions":img.get_size(),"source_compressed":was_compressed,"source_format":original_format,"cpu_format":img.get_format()}
