"""A103 narrow, source-hash-checked import policy for validated opaque house maps.

Not executed automatically by this candidate. Integration must call tune() AFTER
staging and AGAIN after the first Godot clean import; the second Godot import
then materializes the actual mip chain. No JPEG, shader, material, geometry,
road, leaf, alpha or displacement changes. No runtime texture allocations.
"""
from pathlib import Path
import argparse, hashlib, json, re

MAPS = (
    "white_plaster_02/clean-plaster.jpg",
    "white_plaster_02/nor_gl.jpg",
    "white_plaster_02/rough.jpg",
    "wood_floor/diffuse.jpg",
    "wood_floor/nor_gl.jpg",
    "wood_floor/rough.jpg",
    "wood_floor/ao.jpg",
    "marble_01/diffuse.jpg",
    "marble_01/nor_gl.jpg",
    "marble_01/rough.jpg",
    "marble_01/ao.jpg",
)
PREFIX = "assets/generated/house-a15/materials/"
REPO = Path(__file__).resolve().parents[1]

def policy(name):
    # A103 tested lossless decoded source pixels. Do not let a general lean
    # tuner re-compress, downsize, or auto-convert these exact candidate maps.
    return {
        "mipmaps/generate": "true",
        "mipmaps/limit": "-1",
        "compress/mode": "0",
        "compress/normal_map": "1" if name.endswith("/nor_gl.jpg") else "0",
        "process/size_limit": "0",
        "detect_3d/compress_to": "0",
    }

def intended_content(original, name):
    if not re.search(rb'(?m)^importer="texture"\r?$', original):
        raise ValueError("not a Godot texture import file: " + name)
    if not re.search(
        rb'(?m)^source_file="res://' + re.escape((PREFIX+name).encode()) + rb'"\r?$',
        original,
    ):
        raise ValueError("unexpected resource identity: " + name)
    updated = original
    changes = {}
    for key, value in policy(name).items():
        pattern = rb"(?m)^" + re.escape(key.encode()) + rb"=([^\r\n]*)"
        matches = re.findall(pattern, updated)
        if len(matches) != 1:
            raise ValueError(f"{name}: expected one {key}, got {len(matches)}")
        old = matches[0].decode()
        if old != value:
            updated = re.sub(pattern, lambda _: key.encode()+b"="+value.encode(), updated)
            changes[key] = [old, value]
    return updated, changes

def source_hashes(manifest):
    items = json.loads(Path(manifest).read_text(encoding="utf-8"))
    hashes = {}
    for group, row in items.items():
        for entry in row["maps"].values():
            hashes[group+"/"+entry["file"]] = entry["sha256"].lower()
    return hashes

def tune(native, *, manifest=REPO/"assets/source-house-a15/materials/manifest.json",
         apply=False, allow_missing_imports=False, verify=False):
    native = Path(native).resolve()
    hashes = source_hashes(manifest)
    result = []
    writes = []
    for name in MAPS:
        tex = native / PREFIX / name
        if not tex.is_file():
            raise FileNotFoundError(tex)
        digest = hashlib.sha256(tex.read_bytes()).hexdigest()
        if digest != hashes[name]:
            raise ValueError("source hash mismatch: " + str(tex))
        imp = Path(str(tex)+".import")
        if not imp.is_file():
            if not allow_missing_imports or verify:
                raise FileNotFoundError(imp)
            result.append({"name":name, "sha256":digest, "pending_first_godot_import":True})
            continue
        original = imp.read_bytes()
        updated, changes = intended_content(original, name)
        if verify and changes:
            raise ValueError("required mip policy not applied: "+name+" "+str(changes))
        result.append({"name":name, "sha256":digest, "changes":changes})
        if changes:
            writes.append((imp, updated))
    # Validate EVERY input before mutating any metadata. Exact bytes outside
    # the listed parameter values are retained, including LF/CRLF and UID.
    if apply:
        for imp, updated in writes:
            imp.write_bytes(updated)
    return {"allowlisted_maps":len(MAPS), "changed_imports":len(writes),
            "applied":apply, "verify_only":verify, "results":result}

if __name__ == "__main__":
    p=argparse.ArgumentParser()
    p.add_argument("--native",type=Path,default=REPO/"native")
    p.add_argument("--source-manifest",type=Path,default=REPO/"assets/source-house-a15/materials/manifest.json")
    p.add_argument("--allow-missing-imports",action="store_true")
    mode=p.add_mutually_exclusive_group()
    mode.add_argument("--apply",action="store_true")
    mode.add_argument("--verify",action="store_true")
    a=p.parse_args()
    print(json.dumps(tune(a.native,manifest=a.source_manifest,apply=a.apply,
                         allow_missing_imports=a.allow_missing_imports,verify=a.verify),indent=2))
