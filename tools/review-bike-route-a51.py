from pathlib import Path
import json, statistics
from PIL import Image,ImageOps,ImageDraw
root=Path('qa/quality/M4/bikes-a51');wide=root/'wide';r=json.loads((wide/'route.json').read_text(encoding='utf-8'));assert r['rendered'] and len(r['bikes'])==4 and len(r['lod_comparison'])==2
resume=json.loads((wide/'resume.json').read_text(encoding='utf-8'));assert resume['rendered'] and len(resume['restored'])==4
before=json.loads((root/'before-rider-camera-fix/route.json').read_text(encoding='utf-8'))
def err(d):return max(x['actual_wrist_error_m'] for b in d['bikes'] for x in b['actual_driver_targets'].values())
for d in [wide,root/'before-rider-camera-fix',root/'interrupted-rider-camera-run']:
 imgs=sorted(d.glob('*.png'))
 if not imgs:continue
 sheet=Image.new('RGB',(960,310*((len(imgs)+1)//2)),(24,30,31));dr=ImageDraw.Draw(sheet)
 for i,p in enumerate(imgs):
  im=Image.open(p).convert('RGB');im.save(p.with_suffix('.jpg'),quality=87,optimize=True);im=ImageOps.contain(im,(472,276));x=(i%2)*480+4;y=(i//2)*310;sheet.paste(im,(x,y+19));dr.text((x+4,y+4),p.stem,fill='white')
 sheet.save(d/'contact.jpg',quality=86,optimize=True)
fp=[x['median_fps'] for x in r['renders'] if 'median_fps' in x];comparisons=[]
for x in r['lod_comparison']:
 comparisons.append({'site':x['site'],'high_triangles':sum(t['native_triangles'] for t in x['all_high']),'adaptive_triangles':sum(t['native_triangles'] for t in x['adaptive']),'high_fps':x['before']['median_fps'],'adaptive_fps':x['after']['median_fps']})
review={'technical':'PASS four actual source motorbikes; drive, steer, lean, brake; separate grip contacts, no powered reverse; safe exit, test simultaneous native touch on scooter, actual engine audio and POV. Final staggered scooter bay solved blocked ray; actual Continue restores all four.', 'native_route':r,'resume':resume,'initial_max_wrist_error_m':err(before),'final_max_wrist_error_m':err(r),'total_odometer_m':sum(b['actual_odometer_m'] for b in r['bikes']),'adaptive_vehicle_lod':comparisons,'native_fps_median_range':[min(fp),max(fp)],'visual_gate':'FAIL', 'performance_gate':'FAIL','physical_android':False,'visual_review':'Visible source helmet, handlebars, fork, wheels and rider actual pose. Distinct silhouettes. Low-res edge aliasing, ordinary source carrier and face, sparse landscape, black mirror glass, simplified road/grass and blocky farm building; not photoreal. Kinematic lean is not rigid-body tire simulation. Test positions explicitly staged between canopy exit and common-road tests. Improvement from prior source contacts, not final visual or device acceptance.', 'prior_attempts':'Initial actual four-bike pass, then camera and rider repair exposed repeat-input ignition/seat remount and blocked scooter access. Fixed edge latch, remount cooldown, canopy quarter camera, staggered scooter parking and actual floor-ray staging; headless and final actual regression route passed.'}
(root/'review.json').write_text(json.dumps(review,indent=2)+'\n',encoding='utf-8')
ledger=Path('qa/quality/ledger.json');l=json.loads(ledger.read_text(encoding='utf-8'));l['last_checkpoint']='A51 actual native four motorcycles, source rider and adaptive source vehicle LODs, corrected access and Continue; visual/performance fail, A52 aquatic work next.'
for m in l['milestones']:
 if m['id'] in ['M4','M5']:
  m['evidence']+=['qa/quality/M4/bikes-a51/review.json','qa/quality/M4/bikes-a51/wide/route.json','qa/quality/M4/bikes-a51/wide/resume.json'];m['review']=m.get('review','')+' A51 four actual rideable source motorcycles with ignition, brake, native simultaneous touch, physical safe exit and Continue. Six vehicle LOD sets reduce mounted/parked render geometry but broader FPS and visual goals fail.'
ledger.write_text(json.dumps(l,indent=2)+'\n',encoding='utf-8')
with Path('GRAND-PLAN.md').open('ab') as p:p.write(b'\n\n### A50-A51 vehicle gameplay checkpoint\n- A50: three source cars, real ignition/driving/braking, driver doors, shutter collision, source seated IK and actual handheld touch, saved parking and Continue.\n- A51: 4 source bikes including separate audited scooter; real steering/fork/wheel motion, bounded kinematic lean, separate hands/foot contact, physical safe exit, engine recordings, actual native touch and Continue. Actual authored vehicle LODs for 6 models, substantially fewer triangles without a broad FPS pass.\n- M1 FAIL, M2-M5 PARTIAL, M6/M7 NOT_STARTED. Honest visual defects: low-detail grass, farm structures, character pose and materials; neither physical Android nor hyperreal graphics accepted. Next A52 fish cells/waterfowl.\n')
print('A51_REVIEW',review['total_odometer_m'],review['initial_max_wrist_error_m'],review['final_max_wrist_error_m'],review['native_fps_median_range'],comparisons)
