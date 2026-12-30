# A134-SW bounded native source-only QA
Exact runtime base R5 2dec8ab1d2245c1d79e648ec31b449958afd55cb. Only overlays three QA native files and candidate shader (unchanged from prior proof). No production scene/default, terrain, gameplay, façade, lighting, capture helper or time mutation outside isolated QA. Existing exact photographed A121R2 original required (SHA 3e31234660d948271526e01f79a9eec137bf0d7d14b8ec8907728e6f29e99e1f); candidate SHA 06f51e614277f90625153b26729bf1b381a1265a799463b26215fb4a608a8af0.
 
Run in staged CI with **clear scenario first, 4x MSAA**. One actual SW orientation, one pair, real historical clock May25 2027 11:30 WIB 13.5%/794 W/m². Output exactly 1280x720 and scale=1. Read actual GPU, projection and frame settings from proof. Capture baseline and candidate 12 observed frame_post_draw events; per frame wait 90s, shell 150s no checkpoint/540s total. Failed runs retain checkpoint and partial output. External process group termination only this run. Do not rerun heavy multi-view automatically.
```bash
export ELY_A134_OUT="$PWD/qa/a134-sw-clear-4x"
export ELY_A134_SCENARIO=clear ELY_A134_MSAA=4
export XDG_DATA_HOME="$PWD/qa/a134-sw-user-clear-4x"
python watch_native.py xvfb-run -a godot --path native --rendering-method gl_compatibility --audio-driver Dummy --resolution 1280x720 res://estate_a134_sw_bounded_qa.tscn
python quantify_sw_ab.py "$ELY_A134_OUT"
```
If 4x baseline stalls or is too expensive, separate explicit 1x **diagnostic** output directory and fresh XDG sandbox; both paired images identical 1x, no production quality downgrade. Do not compare 4x baseline against 1x candidate. Actual overcast May10 11:30 (97.5%/515) and night May25 21:00 (98%/0) are separate optional scenario runs only after clear proof and root approval. All share exact source SW mango root/camera. Same shader uniforms, photo IDs, real clock, sun/ambient/fog/tonemap, lunar binding data, 44-tree proof, 45 lamp fixtures and exact A55 material proof. Source restored; writes disabled.
Manual acceptance: sky should look more natural not washed out; fixed baseline sky-blue proxy and near-neutral cloud proxy separate; inspect actual lower foreground/body unchanged except physically consequent sky radiance/reflections. No all-scene brightness compensation. Cloud proxy is not semantic mask. Compare true matched sky gradients and cloud/body image difference; no automatic visual acceptance.
 
No actual native run in this archive; source-only QA. Stub parse (if present) is syntax-only, not real world. Previous tiny fixture luma improvement and overcast/night exact are prior evidence only.
