"""Actual diagnostic pixel differences inside source magenta owner ROI.
Not a segmentation of alternate coverage; actual native control grid IoU is in proof.json.
"""
import argparse,json,pathlib
import numpy as np
from PIL import Image
def run(out):
 p=pathlib.Path(out);proof=json.loads((p/'proof.json').read_text());assert proof['actual_world']
 def im(name):return np.asarray(Image.open(p/(name+'.png')).convert('RGB'),np.int16)
 baseline=im('original-probe-on');marker=im('source-owner-magenta')
 assert baseline.shape==marker.shape
 mask=(marker[:,:,0]>150)&(marker[:,:,2]>150)&(marker[:,:,1]<80)&(marker[:,:,0]-marker[:,:,1]>70)&(marker[:,:,2]-marker[:,:,1]>70)
 assert int(mask.sum())>0,'actual source owner marker missing'
 Image.fromarray((mask*255).astype(np.uint8)).save(p/'actual-source-owner-mask.png')
 rows={}
 pairs=[('original_probe','original-probe-on','original-probe-off'),('restore','original-probe-on','original-restored')]
 if not proof['source_only']:
  pairs+=[('candidate_probe','alternate-probe-on','alternate-probe-off'),('candidate_vs_original_on','original-probe-on','alternate-probe-on'),('candidate_vs_original_off','original-probe-off','alternate-probe-off')]
 for label,a,b in pairs:
  aa=im(a);bb=im(b);assert aa.shape==bb.shape==baseline.shape
  delta=np.abs(aa-bb);changed=delta.max(axis=2)>8
  union=(changed|mask).sum();intersection=(changed&mask).sum()
  luma=lambda x:np.dot(x,np.array([.2126,.7152,.0722]))
  rows[label]={'source_owner_roi_pixels':int(mask.sum()),'mean_abs_rgb_in_source_roi':delta[mask].mean(axis=0).tolist(),'median_luma_before':float(np.median(luma(aa[mask]))),'median_luma_after':float(np.median(luma(bb[mask]))),'source_roi_changed_pixels':int(intersection),'native_changed_pixel_mask_iou_vs_source_owner_roi':float(intersection/union) if union else None,'not_candidate_occupancy_mask':True}
 (p/'actual-world-roi-diagnostics.json').write_text(json.dumps(rows,indent=2)+'\n')
 print('A139_ACTUAL_SOURCE_ROI_DIAGNOSTIC',int(mask.sum()),'no visual acceptance')
if __name__=='__main__':
 a=argparse.ArgumentParser();a.add_argument('--out',required=True);run(a.parse_args().out)
