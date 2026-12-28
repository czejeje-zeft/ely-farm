"""Strict A103 parity proof validator: allow only explicit raw-source QA warnings."""
import argparse,json,re
from pathlib import Path

def validate(log,manifest):
    paths={"res://assets/generated/house-a15/materials/"+x for x in manifest["narrow_house_texture_policy"]["map_paths"]}
    assert len(paths)==11
    prefix="WARNING: Loaded resource as image file, this will not work on export: '"
    suffix="'. Instead, import the image file as an Image resource and load it normally as a resource."
    seen=set();rows=None
    for line in log.splitlines():
        if re.search(r"SCRIPT ERROR|Parse Error|ERROR:|Leaked instance|ObjectDB",line):raise ValueError("Actual mip QA failed: "+line)
        if "WARNING:" in line:
            if not (line.startswith(prefix) and line.endswith(suffix)):raise ValueError("Unexpected warning: "+line)
            source=line[len(prefix):-len(suffix)]
            if source not in paths or source in seen:raise ValueError("Unknown/duplicate raw QA warning: "+line)
            seen.add(source)
        marker="A103_ACTUAL_IMPORT_PARITY_PASS "
        if line.startswith(marker):
            if rows is not None:raise ValueError("Duplicate parity proof")
            count,payload=line[len(marker):].split(" ",1)
            if int(count)!=11:raise ValueError("Wrong parity count")
            rows=json.loads(payload)
    if not isinstance(rows,list) or len(rows)!=11 or {r["path"] for r in rows}!=paths:raise ValueError("Missing actual exact 11-map parity proof")
    for row in rows:
        if row["dimensions"]!="(1024, 1024)" or row["levels"]!=10 or row["mip0_and_all_lower_levels_exact"] is not True or row["normal_renormalized"]!=(row["path"].endswith("/nor_gl.jpg")):
            raise ValueError("Mip proof mismatch: "+repr(row))
    return {"actual_mip_parity":True,"exact_maps":11,"raw_qa_warning_count":len(seen),"all_lower_mip_bytes_equal":True,"unexpected_warning_count":0}

if __name__=="__main__":
    p=argparse.ArgumentParser();p.add_argument("log",type=Path);p.add_argument("manifest",type=Path);a=p.parse_args()
    print("A106_A103_STRICT_PARITY_VALIDATED",json.dumps(validate(a.log.read_text(encoding="utf-8"),json.loads(a.manifest.read_text(encoding="utf-8")))))
