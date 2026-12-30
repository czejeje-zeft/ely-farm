"""Only candidate seven embedded glTF texture imports; preserve source sizes, enable VRAM & mip."""
import argparse,pathlib,json,hashlib,re
P=pathlib.Path
p=argparse.ArgumentParser();p.add_argument('--directory',type=P,required=True);p.add_argument('--proof',type=P,required=True);a=p.parse_args()
d=a.directory.resolve();expected=['A149-Ketapang-near_bark-neutral.jpg','A149-Ketapang-near_nor_gl.jpg','A149-Ketapang-near_Rough.png']+[f'A149-Ketapang-near_leaf-surrogate-{i}.png' for i in range(4)]
rows={}
for n in expected:
 src=d/n;imp=d/(n+'.import');assert src.is_file() and imp.is_file(),n
 s=imp.read_text();head,sep,tail=s.partition('[params]\n');assert sep
 params=dict(line.split('=',1) for line in tail.splitlines() if '=' in line)
 assert params['compress/mode'] in ['0','2'] and params['mipmaps/generate']=='true' and params['process/size_limit']=='0'
 old=dict(params);params['compress/mode']='2';params['mipmaps/generate']='true';params['detect_3d/compress_to']='0'
 if 'nor_gl' in n:params['compress/normal_map']='1'
 imp.write_text(head+'[params]\n\n'+'\n'.join(k+'='+v for k,v in params.items())+'\n')
 rows[n]={'source_sha256':hashlib.sha256(src.read_bytes()).hexdigest(),'changes':{k:[old.get(k),v] for k,v in params.items() if old.get(k)!=v},'import_sha256':hashlib.sha256(imp.read_bytes()).hexdigest()}
a.proof.write_text(json.dumps({'candidate_only':True,'unchanged_resolution':True,'images':rows},indent=2)+'\n')
print('A149_CANDIDATE_ONLY_VRAM_MIP_POLICY_7')
