# S7B – nine source-backed silage bunkers, isolated candidate

Base: czejeje-zeft/ely-farm commit e38ea159c8621d4b517976e73b121690b74e695d. No push, no Windows writes, no changed models/assets. Godot 4.8 stable (cloud headless).

## Integration seam
Replace only native/sim_feed_preservation_s7.gd, native/feed_preservation_bunker_port_s7.gd, native/feed_preservation_bindings_s7.gd with the three candidate files. Existing classes, default bin1 methods, runtime v4, single climate/utility/ledger, asset loading and catalog/zone schema preserved. A113R2 legacy save with no job reservation field accepted. A115 compose after preserved source review; do not overwrite unrelated interior or landscape scripts. Legacy original source ports need to remain disabled as existing S7 startup expects. Proof now reports 27 physical source controls (previously 3), 9 sources, 16 storage labels, 7 unrelated pending grain/hay readouts; update old assertion counts in integration test. Bunker1 still uses legacy private processing reserve; bins 2–9 reserve raw material directly in their actual private bin, then atomically consume/replace it in that same bin. No new physical or logical zones. Simultaneous curing timers independent on shared clock.

## Replay
QA fixture contains exact dependency sources pulled from e38, original historical climate bank and guard SHA checked at runtime, plus three candidate files. In Godot 4.8:
- godot --headless --editor --path fixture --import --quit
- godot --headless --path fixture --script qa_ninth.gd
- godot --headless --path fixture qa_ports_ninth.tscn
Both logs captured from current final source, exit 0, no SCRIPT ERROR/FAIL/ERROR. Runtime QA uses actual native simulation classes, historical ERA5 source, actual crop sow/growth/harvest not fabricated stock. Physical QA uses exact original ForageA20Bunker/Port/EstatePlayer and canonical original nine bunker positions, 27 source body IDs/transforms. Unrelated grain gauge labels are fixtures, not full grain building test. Actor position manually placed at 1m; actual guard and out-of-reach check invoked; no full open world locomotion or renderer test. Source silo models omitted in headless fixture (no assets changed). No real world agricultural guarantees.

## Results
First and ninth real source crops each give 12766g wet/4468g DM, each uses 192Wh; each cured after its own 21 game days, 1 day apart: 11742g wet/4110g DM, 358g DM loss and 666g water removed, exactly balanced. Total preserved ingredient 8220g DM, complete verified species ration 0g. Restore rejects wrong destination, forged source receipt, unreceipted stock; unqualified stock excluded even before restore. Actual zone capacities unchanged; capacity fail tested by temporary reduced ninth capacity, restores exact initial zone after test. Actual physical controls 27/27 unchanged instance IDs and global transforms. No merchant buy/public private-transfer; Year1 arrival explicitly remains blocked. Outputs not saleable.

## Limits / next
Only maize stover is implemented. Maximum 200kg source batch per bunker, nine independent bunkers, no withdrawal path; actual calibrated throughput and storage filling cannot be claimed. Existing seven grain/hay ports, whole-farm harvest capacity, dry grain/hay processing, actual mixing/ration validation, withdrawal/distribution, storage longevity/quality, all other ingredients still need development. Do not interpret this as livestock arrival readiness. The original asset geometry and production entry point have not been rendered or run here; parent must run full A115 New/Continue source replay and release regression before push.

