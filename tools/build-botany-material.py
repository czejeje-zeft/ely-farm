"""Reproject interior leaf/petal photographic microstructure from CC0 periwinkle.
Only luminance detail transfers, not the silhouette, pigment or species identity.
"""
from pathlib import Path
from PIL import Image,ImageFilter,ImageStat
import math,json,hashlib
ROOT=Path(__file__).resolve().parents[1];out=ROOT/'assets/source-botany'
src=ROOT/'dist/models/periwinkle_plant_diff_1k.png'
image=Image.open(src).convert('RGBA')
def sample(name,start,end,width):
    dx,dy=end[0]-start[0],end[1]-start[1];L=math.hypot(dx,dy);px,py=-dy/L,dx/L
    im=Image.new('L',(256,128))
    for u in range(256):
        t=.06+.86*u/255
        x,y=start[0]+dx*t,start[1]+dy*t
        def good(k):
            a,b=round(x+px*k),round(y+py*k)
            if not(0<=a<image.width and 0<=b<image.height):return False
            c=image.getpixel((a,b));return c[3]>200 and max(c[:3])>35
        widths=[]
        for sign in (-1,1):
            k=0
            while k<width and good((k+1)*sign):k+=1
            widths.append(k)
        for v in range(128):
            q=(v/127)*2-1
            k=q*widths[0 if q<0 else 1]*.85
            a,b=round(x+px*k),round(y+py*k)
            c=image.getpixel((a,b))
            l=int(.21*c[0]+.72*c[1]+.07*c[2])
            im.putpixel((u,v),l)
    # Keep true measured low/mid-frequency veins and striations, neutralize pigment.
    mean=ImageStat.Stat(im).mean[0];blur=im.filter(ImageFilter.GaussianBlur(4))
    result=Image.new('L',im.size)
    for y in range(im.height):
        for x in range(im.width):
            a=im.getpixel((x,y));b=blur.getpixel((x,y))
            lum=128+(a-mean)*1.0+(a-b)*.95
            result.putpixel((x,y),max(60,min(205,round(lum))))
    target=out/name;result.save(target)
    return {'file':name,'sha256':hashlib.sha256(target.read_bytes()).hexdigest(),'reprojection':{'from':start,'to':end,'max_halfwidth':width}}
records=[sample('leaf-micro.png',(347,979),(604,838),85),sample('petal-micro.png',(408,354),(358,265),55)]
manifest={'source':'https://polyhaven.com/a/periwinkle_plant','license':'CC0','source_file':str(src.relative_to(ROOT)).replace('\\','/'),'source_sha256':hashlib.sha256(src.read_bytes()).hexdigest(),'note':'Periwinkle photo material used only as neutral microstructure approximating leaf and petal tissue, not a true jasmine/portulaca photo or species claim.','derivatives':records}
(out/'photo-material-manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('BOTANY_PHOTO_MICRO_OK',records)
