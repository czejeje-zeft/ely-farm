# Evidence-aware milestone gate, not an automatic visual quality detector.
import argparse,json,pathlib,sys
root=pathlib.Path(__file__).resolve().parents[1]
p=argparse.ArgumentParser()
p.add_argument('--require',choices=[f'M{i}' for i in range(8)])
args=p.parse_args()
ledger=json.loads((root/'qa/quality/ledger.json').read_text())
rows=ledger['milestones'];assert [r['id'] for r in rows]==[f'M{i}' for i in range(8)]
criteria=ledger['rules'];valid={'PASS','FAIL','PARTIAL','BLOCKED','IN_PROGRESS','NOT_STARTED'}
seen_not_pass=False
for r in rows:
    assert r['status'] in valid,(r['id'],r['status'])
    if r['status']=='PASS':
        assert not seen_not_pass, f"{r['id']} cannot pass before dependency gate"
        assert r['evidence'],f"{r['id']}: no evidence"
        for f in r['evidence']:assert (root/f).is_file(),f"{r['id']}: missing {f}"
        if r['id'] not in ('M0',):
            assert r.get('visual_scores'),f"{r['id']}: visual score absent"
            assert min(r['visual_scores'].values())>=criteria['visual_minimum_per_category'],f"{r['id']}: weak category"
            assert sum(r['visual_scores'].values())/len(r['visual_scores'])>=criteria['mean_minimum'],f"{r['id']}: mean"
            assert r.get('review'),f"{r['id']}: review absent"
        for task in r.get('required_gameplay_tasks', []):
            assert task.get('status') == 'PASS', f"{r['id']}/{task['id']}: gameplay incomplete"
            assert task.get('evidence'), f"{r['id']}/{task['id']}: gameplay evidence absent"
            for f in task['evidence']: assert (root/f).is_file(), f"{r['id']}/{task['id']}: missing {f}"
        if r['id'] == 'M7' and criteria.get('user_acceptance_required_for_release'):
            assert r.get('user_release_acceptance') is True, 'M7 requires explicit user release acceptance'
    else:seen_not_pass=True
    print(r['id'],r['status'],r['name'])
assert ledger['current'] in [r['id'] for r in rows], 'unknown current milestone'
print('QUALITY_LEDGER_VALID actual review required for every visual gate')
if args.require:
    row=next(r for r in rows if r['id']==args.require)
    if row['status']!='PASS':
        print(f"QUALITY_GATE_NOT_PASSED {args.require} {row['status']}")
        sys.exit(2)
    print(f'QUALITY_GATE_PASSED {args.require}')
