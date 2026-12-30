"""Fail-closed actual 1280x700 locked ROI review. Never label photoreal or acceptance from numerical metrics."""
import sys,json,pathlib,hashlib
from PIL import Image, ImageDraw
import numpy as np
p=pathlib.Path(sys.argv[1]);ref=pathlib.Path(sys.argv[2]);reference=json.loads((ref/"reference.json").read_text());assert reference["actual_native"] and reference["terrain_not_copied"];proof=json.loads((p/'a151-proof.json').read_text())
assert proof['actual_native'] and proof['mode']=='grass+r5' and proof['normal_menu_new_save_continue'] and proof['forced_postapply_exact_rollback'] and proof['visual_geometry_and_weather_parity']
polys={2:[(772.926,275.187),(823.8,486.342),(492.2,486.344),(543.072,275.188)],6:[(699.702,350.309),(707.822,373.333),(608.178,373.333),(616.298,350.309)]}
def rgb(f):
 im=Image.open(f).convert('RGB');assert im.size==(1280,700),f
 return np.array(im,dtype=np.int16)
def stats(im,mask):
 x=im[mask];l=x@np.array([.2126,.7152,.0722])
 gray=np.all(x==96,axis=1)
 return {'roi_gray96_count':int(gray.sum()),'roi_gray96_fraction':float(gray.mean()),'roi_luma_median':float(np.median(l)),'full_gray96_count':int(np.all(im==96,axis=2).sum())}
def diff(a,b,mask):
 d=np.abs(a[mask]-b[mask]);return {'mean_abs':float(d.mean()),'gt4':float(np.any(d>4,axis=1).mean())}
result={'manual_visual_review_required':True,'reference_r5_terrain_installed':True,'views':[],'visual_accepted':False}
for n,poly in polys.items():
 m=Image.new('1',(1280,700));ImageDraw.Draw(m).polygon(poly,fill=1);mask=np.array(m,dtype=bool)
 ims={k:rgb(p/f'grass-{n}m-{k}.png') for k in ['original-A','original-A2','candidate-B','candidate-B2','original-restored']}
 row={'distance':n,'stats':{k:stats(v,mask) for k,v in ims.items()},'A_A':diff(ims['original-A'],ims['original-A2'],mask),'B_B':diff(ims['candidate-B'],ims['candidate-B2'],mask),'A_B':diff(ims['original-A'],ims['candidate-B'],mask),'A_restored':diff(ims['original-A'],ims['original-restored'],mask)}
 # Hold if candidate reveals more literal gray or existing ROI has extensive gray.
 a=row['stats']['original-A'];b=row['stats']['candidate-B'];row['gray_regression']=b['roi_gray96_fraction']>a['roi_gray96_fraction']+.001 or b['full_gray96_count']>a['full_gray96_count']+896
 row['existing_gray_hold']=max(b['roi_gray96_fraction'],row['stats']['candidate-B2']['roi_gray96_fraction'])>.003 or max(b['full_gray96_count'],row['stats']['candidate-B2']['full_gray96_count'])>896
 ref_name=f'a145-{n}m-candidate-contact.png'
 accepted=ref/ref_name;assert hashlib.sha256(accepted.read_bytes()).hexdigest()==reference['reference_rasters'][ref_name]
 ref_im=rgb(accepted);row['approved_R4_candidate_stats']=stats(ref_im,mask)
 row['B_vs_approved_R4']=diff(ref_im,ims['candidate-B'],mask)
 row['B2_vs_approved_R4']=diff(ref_im,ims['candidate-B2'],mask)
 row['file_sha256']={k:hashlib.sha256((p/f'grass-{n}m-{k}.png').read_bytes()).hexdigest() for k in ims}
 result['views'].append(row)
result['approved_R4_reference']=reference
result['hold_gray_or_regression']=any(x['gray_regression'] or x['existing_gray_hold'] for x in result['views'])
(p/'a151-independent-score.json').write_text(json.dumps(result,indent=2));print("A151_SCORE_REVIEW_REQUIRED",result['hold_gray_or_regression'])

