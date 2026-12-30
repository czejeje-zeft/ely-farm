"""Only exact archived actual owner inputs, no full world or Terrain3D."""
import pathlib,zipfile,json,hashlib,sys,shutil
P=pathlib.Path; zpath=P(sys.argv[1]); stage=P(sys.argv[2]); fixture=P(sys.argv[3])
sha=lambda b:hashlib.sha256(b).hexdigest()
assert sha(zpath.read_bytes())=="17dfb07ad70748f8f4e0eb2a43942c32a6c917c8472157d3fd57f02c9711fcec"
with zipfile.ZipFile(zpath) as z:
 specs={"world-source-receipt.json":("actual-world-source.json",82998,"f3e6a25fb6fc76feb56a4e90b8e0e988cd7de5cfa8cad52c5b054bf8be6e587d"),
 "runtime-lawn_coverage125.bin":("runtime-lawn_coverage125.bin",204800,"f68d5ce4cc1b2eef6d7ddf54fd811066d584bee5c2112bd58b6aaafc21002330"),
 "runtime-lawn_pbr125.bin":("runtime-lawn_pbr125.bin",5592404,"2329fbe2d8180e71fb62601fbec3cdec84831d90acc40ba4d1f1c5e042d3de20")}
 for src,(name,n,h) in specs.items():
  b=z.read("a139-world-source/"+src);assert len(b)==n and sha(b)==h,src
  (stage/name).write_bytes(b)
r=json.loads((stage/"actual-world-source.json").read_text());old=json.loads((stage/"r4-native-texture-receipt.json").read_text())
assert r["actual_world"] and r["actual_world_source_mapping_complete"] and r["tile_world"]==[-92,-109,38,50] and r["protected_a57_world_rect"]==[-88,-107,31,31.5]
assert r["material_receipt"]["count"]==old["count"]==27
assert [x["name"] for x in r["material_receipt"]["textures"]]==[x["name"] for x in old["textures"]]
diff=[a["name"] for a,b in zip(r["material_receipt"]["textures"],old["textures"]) if a!=b]
assert diff==["lawn_coverage125"],diff
assert r["relief_strength"]==r["contact_strength"]==r["wetness"]==0
assert r["source_shader_sha256"]==sha((stage/"estate_a125r2_lawn_pbr_candidate.gdshader").read_bytes())
shutil.copyfile(fixture/"native/a151_original_rd_fixture.gd",stage/"a151_original_rd_fixture.gd")
shutil.copyfile(fixture/"native/a151_original_rd_fixture.tscn",stage/"a151_original_rd_fixture.tscn")
project=stage/"project.godot";text=project.read_text()
assert "[rendering]" in text and 'renderer/rendering_method="gl_compatibility"' in text
for key in ["rendering_device/fallback_to_opengl3","rendering_device/fallback_to_d3d12","rendering_device/fallback_to_vulkan"]:
 assert key not in text; text+="\n"+key+"=false\n"
project.write_text(text)
assert not (stage/"addons/terrain_3d").exists()
print("A151_ORIGINAL_RD_EXACT_ACTUAL_RUNTIME_TEXTURES_STAGED 27 26+1")
