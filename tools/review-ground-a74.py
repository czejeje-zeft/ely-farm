"""Create a matched A74 native proof contact sheet; no synthesized frames."""
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import json
from statistics import median
base=Path(__file__).resolve().parents[1]/"qa/quality/M6/ground-a74/compatibility"
proof=json.loads((base/"visual.json").read_text(encoding="utf8"))
assert proof["actual_native"] and proof["actors_active"] and proof["fixed_scale"]==.8
rows=proof["samples"];assert len(rows)==9 and all(abs(r["scale"]-.8)<1e-6 for r in rows)
sites=["courtyard","path-close","road-edge"]
tags=["baseline","candidate","baseline-repeat"]
w,h=640,288
out=Image.new("RGB",(w*3, len(sites)*(h+32)),(20,24,21));d=ImageDraw.Draw(out)
font=ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf",17)
for j,site in enumerate(sites):
    group=[next(r for r in rows if r["site"]==site and r["variant"]==tag) for tag in tags]
    for i,(tag,r) in enumerate(zip(tags,group)):
        im=Image.open(base/r["file"]).convert("RGB")
        im.thumbnail((w,h))
        x,y=i*w,j*(h+32)
        out.paste(im,(x,y+32))
        d.text((x+8,y+6),f"{site} | {tag} | {r['median_fps']:.1f} FPS",font=font,fill=(235,239,234))
    benchmark=median([group[0]["median_fps"],group[2]["median_fps"]])
    delta=(group[1]["median_fps"]/benchmark-1)*100
    print(site,"median baseline reference",round(benchmark,2),"candidate",round(group[1]["median_fps"],2),"change",round(delta,1),"%")
out.save(base.parent/"A74-real-matched-review.jpg",quality=94)
print("A74 contact sheet saved",base.parent/"A74-real-matched-review.jpg")
