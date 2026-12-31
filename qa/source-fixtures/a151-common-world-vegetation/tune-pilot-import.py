from pathlib import Path
r=Path(__file__).resolve().parent/'import-pilot'
for p in r.glob('*.png.import'):
 if not p.name.startswith(('old-','albedo-')):continue
 s=p.read_text().replace('compress/mode=0','compress/mode=2').replace('mipmaps/generate=false','mipmaps/generate=true').replace('process/size_limit=0','process/size_limit=2048').replace('detect_3d/compress_to=1','detect_3d/compress_to=0')
 p.write_text(s)
