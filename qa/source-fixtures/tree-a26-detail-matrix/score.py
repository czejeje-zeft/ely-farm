"""No photorealism pass: report actual raster, assess source geometry separately from alpha bleed."""
import json
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import binary_fill_holes
p=Path('fixture/out')
r=json.loads((p/'proof.json').read_text())
assert r['source_only'] and not r['actual_estate'] and r['source_restored'] and r['shadow_original_texture_all']
rows=[x for x in r['records'] if 'capture' in x]
assert len(rows)==18
assert len([x for x in rows if not x['restore']])==16
def read(w,m,d,c='original'):
    x=next(x for x in rows if Path(x['capture']).name==f'{w}-{m}-d{d}-{c}.png')
    assert x['size']==[1280,700] and x['msaa']==0
    a=np.asarray(Image.open(p/Path(x['capture']).name).convert('RGB')).astype(float)
    return x,a
def mask(a):
    # Foreground canopy confined to upper half; sky itself is unique pink.
    # Pixel difference vs actual sampled sky allows dark lit branches too.
    roi=a[:350,150:1130]
    sky=np.median(roi[:20,:50],axis=(0,1))
    assert np.max(np.abs(roi[:20,:50]-sky))<1
    m=np.max(np.abs(roi-sky),axis=2)>24
    ys,xs=np.where(m)
    assert len(xs)>100
    bounds=[int(xs.min()),int(ys.min()),int(xs.max()),int(ys.max())]
    area=int(m.sum()); denom=(bounds[2]-bounds[0]+1)*(bounds[3]-bounds[1]+1)
    pix=roi[m]; lum=(pix*[.2126,.7152,.0722]).sum(axis=1)
    return m,dict(area_pixels=area,coverage=float(m.mean()),bounds_roi=bounds,bbox_fill=area/denom,hole_fill_pixels=int(binary_fill_holes(m).sum()),dark_luma_under35_fraction=float((lum<35).mean()),median_rgb=np.median(pix,axis=0).tolist(),clipped=bool(m[0].any() or m[-1].any() or m[:,0].any() or m[:,-1].any()))
def iou(a,b):return float((a&b).sum()/max(1,(a|b).sum()))
out=[]
for w in ['dry','wet']:
 for d in [9,16]:
    captures={}
    for m in ['eco','detail']:
      for c in ['original','dilation']:
        x,a=read(w,m,d,c); captures[(m,c)]=(x,a,*mask(a))
    x0,a0,*_=captures['eco','original']
    assert all(v[0]['camera']==x0['camera'] and v[0]['sun_energy']==x0['sun_energy'] and v[0]['ambient']==x0['ambient'] and v[0]['shadow_triangles']==30165 for v in captures.values())
    for m in ['eco','detail']:
        x,a,ma,sa=captures[m,'original'];y,b,mb,sb=captures[m,'dilation']
        assert x['geometry_triangles']==y['geometry_triangles']==(108520 if m=='eco' else 150095)
        common=ma&mb
        out.append({"comparison":"edge_only","weather":w,"distance":d,"geometry":m,"before":sa,"after":sb,"mask_iou":iou(ma,mb),"mask_gate":iou(ma,mb)>=.995,"common_rgb_mae":float(np.abs(a[:350,150:1130][common]-b[:350,150:1130][common]).mean())})
    for c in ['original','dilation']:
        x,a,ma,sa=captures['eco',c];y,b,mb,sb=captures['detail',c]
        out.append({"comparison":"geometry_only","weather":w,"distance":d,"texture":c,"eco":sa,"detail":sb,"canopy_area_ratio":sb['area_pixels']/sa['area_pixels'],"mask_iou":iou(ma,mb),"triangle_increase":41575,"source_leaf_card_increase":4168,"inherited_eco_leaf_scale":1.025,"full_detail_leaf_scale":1.0})
    if d==9:
      _,repeat=read(w,'eco',d,'restore')
      assert np.array_equal(a0,repeat),f'{w} restoration changed actual pixels'
print(json.dumps({"source_only":True,"actual_estate_acceptance":False,"hardware_or_android_claim":False,"comparison_count":len(out),"manual_review_required":True,"notes":"Canopy ROI diagnostic, not full biological crown; clipped flags indicate limited frame. Mask is not a pure leaf segmentation and includes visible branches. Dilation must not alter alpha-positive pixels (verified by original mips stage).", "results":out},indent=2))
