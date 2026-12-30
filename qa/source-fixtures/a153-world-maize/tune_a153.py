"""Candidate-only VRAM/mips with no resolution reduction; no source import modification."""
import argparse,pathlib,hashlib,json
p=argparse.ArgumentParser();p.add_argument('--directory',type=pathlib.Path,required=True);p.add_argument('--proof',type=pathlib.Path,required=True);a=p.parse_args()
d=a.directory;rows={}
for n in ['A153-Maize-near_corn_mature_color.png','A153-Maize-near_corn_mature_normal.png']:
 src=d/n;imp=d/(n+'.import');assert src.is_file() and imp.is_file(),n
 s=imp.read_text();head,sep,tail=s.partition('[params]\n');assert sep
 params=dict(x.split('=',1) for x in tail.splitlines() if '=' in x)
 assert params['compress/mode'] in ('0','2') and params['mipmaps/generate']=='true' and params['process/size_limit']=='0'
 old=dict(params);params['compress/mode']='2';params['mipmaps/generate']='true';params['detect_3d/compress_to']='0'
 if 'normal' in n:params['compress/normal_map']='1'
 # Preserve original alpha scissor cut-off, no resolution reduction.
 imp.write_text(head+'[params]\n\n'+'\n'.join(k+'='+v for k,v in params.items())+'\n')
 rows[n]={'source_sha256':hashlib.sha256(src.read_bytes()).hexdigest(),'changes':{k:[old.get(k),v] for k,v in params.items() if old.get(k)!=v},'import_sha256':hashlib.sha256(imp.read_bytes()).hexdigest()}
a.proof.write_text(json.dumps({'candidate_only':True,'unchanged_resolution':True,'images':rows},indent=2)+'\n');print('A153_CANDIDATE_ONLY_VRAM_MIP_POLICY_2')
