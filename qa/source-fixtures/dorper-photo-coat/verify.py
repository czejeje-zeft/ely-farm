import pathlib,sys,json,numpy as np
from PIL import Image
p=pathlib.Path(sys.argv[1]);r=json.loads((p/'native-pen-proof.json').read_text())
assert r['canonical_animals']==206 and r['dorper_count']==24 and r['source_arrival_still_false']
assert len(r['texture_receipts'])==3 and len(r['views'])==3
rows=[]
for i in range(3):
 a,b,c=[np.asarray(Image.open(p/f'lod{i}-{tag}.png').convert('RGB')).astype(np.int16) for tag in ('source','candidate','restored')]
 assert a.shape==b.shape==c.shape
 d=np.abs(a-b);rest=np.abs(a-c)
 marker=np.asarray(Image.open(p/f'lod{i}-owner-marker.png').convert('RGB')).astype(np.int16)
 roi=(marker[:,:,0]>200)&(marker[:,:,1]<70)&(marker[:,:,2]>200)
 # Marker source true visibility, not a hand-selected rectangle. Distant all-Dorper batches count.
 assert int(roi.sum())>=[300,80,80][i], 'insufficient actual source owner visibility'
 candidate_roi=int(np.count_nonzero((d.max(2)>8)&roi)); restore_roi=int(np.count_nonzero((rest.max(2)>8)&roi))
 rows.append({'lod':i,'shape':a.shape,'owner_pixels':int(roi.sum()),'owner_candidate_mae':float(d[roi].mean()),'owner_restore_mae':float(rest[roi].mean()),'owner_candidate_pixels_gt8':candidate_roi,'owner_restore_pixels_gt8':restore_roi,'candidate_mae':float(d.mean()),'candidate_pixels_gt8':int(np.count_nonzero(d.max(2)>8)),'restore_mae':float(rest.mean()),'restore_pixels_gt8':int(np.count_nonzero(rest.max(2)>8))})
 assert candidate_roi>restore_roi and candidate_roi>=[10,4,1][i], 'Candidate raster response not distinguishable from restore drift'
(p/'pixel-metrics.json').write_text(json.dumps(rows,indent=2))
print('DORPER_NATIVE_PEN_PIXEL_RECEIPT',rows)
