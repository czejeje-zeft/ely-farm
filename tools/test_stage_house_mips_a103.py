"""Isolated A103 staging policy test; never writes original project files."""
from pathlib import Path
import shutil, tempfile, hashlib, re
from stage_house_mips_a103 import MAPS, PREFIX, REPO, tune, intended_content

source_native = REPO/"native"
digest = lambda p: hashlib.sha256(p.read_bytes()).hexdigest()
before = {}
with tempfile.TemporaryDirectory(prefix="ely-a103-import-policy-") as work:
    native = Path(work)/"native"
    for name in MAPS:
        src=source_native/PREFIX/name
        dst=native/PREFIX/name
        dst.parent.mkdir(parents=True,exist_ok=True)
        shutil.copy2(src,dst)
        before[src]=digest(src)
        before[Path(str(src)+".import")]=digest(Path(str(src)+".import"))

    # Clean checkout stage creates images only; import sidecars do not exist.
    first=tune(native,apply=True,allow_missing_imports=True)
    assert first["changed_imports"]==0
    assert len(first["results"])==11
    assert all(r["pending_first_godot_import"] for r in first["results"])

    for name in MAPS:
        src=Path(str(source_native/PREFIX/name)+".import")
        dst=Path(str(native/PREFIX/name)+".import")
        shutil.copy2(src,dst)
        # Model the existing lean broad tune on this isolated fixture.
        data=dst.read_bytes()
        data=re.sub(rb'(?m)^compress/mode=\d+',b'compress/mode=2',data)
        data=re.sub(rb'(?m)^process/size_limit=\d+',b'process/size_limit=2048',data)
        dst.write_bytes(data)
        # Preserve UID, resource path, and all non-policy fields exactly.
        new,changes=intended_content(data,name)
        assert changes and b'uid=' in data and b'uid=' in new

    # A non-allowlisted road import sidecar must not change.
    road_src=source_native/"assets/generated/ground-a58/gravel_road/diffuse.jpg.import"
    road=native/"assets/generated/ground-a58/gravel_road/diffuse.jpg.import"
    road.parent.mkdir(parents=True,exist_ok=True)
    shutil.copy2(road_src,road)
    road_digest=digest(road)
    second=tune(native,apply=True)
    assert second["changed_imports"]==11
    assert tune(native,verify=True)["changed_imports"]==0
    assert tune(native,apply=True)["changed_imports"]==0
    assert digest(road)==road_digest
    fixture_imports={Path(str(native/PREFIX/name)+".import"):digest(Path(str(native/PREFIX/name)+".import")) for name in MAPS}

    # A hash mismatch fails before any sidecar write.
    corrupt=native/PREFIX/MAPS[-1]
    with corrupt.open("ab") as f:f.write(b"fixture corruption")
    try:
        tune(native,apply=True)
        raise AssertionError("Expected hash mismatch rejection")
    except ValueError as e:
        assert "source hash mismatch" in str(e)
    assert all(digest(p)==d for p,d in fixture_imports.items())
assert all(digest(p)==d for p,d in before.items())
print("A103_STAGING_DURABILITY_PASS clean metadata absent -> 11 deferred -> 11 applied -> verify -> idempotent; lean compression/size overridden only exact 11; unrelated road untouched; source hash fail-closed; production files unchanged")
