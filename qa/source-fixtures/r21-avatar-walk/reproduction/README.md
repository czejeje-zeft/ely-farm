# Exact R21 diagnostic source recipe (no binary in Git)

Use this inside a **throwaway** R5 stage, not production. R21 native technical pass archive SHA a35caa23f2255792fb010c0eae6cadf894dc80d440967aaec679d77b061e608e; R5 base 2dec8ab1d2245c1d79e648ec31b449958afd55cb. Original Microsoft Rocketbox repository commit 0943055db6ec570bcef9f2c8b41c9e5467c808f9 and MIT license, official source files size/Git SHA/SHA256 all pinned. Eight original files total 94,237,252 bytes. Blender exact executable found in Debian amd64 Trixie package `blender=4.3.2+dfsg-2`, `blender-data=4.3.2+dfsg-2`. Official .deb SHA256 72059c2362953cedf7cce468cfc48b87338358731400cd71fd3d688be119daab, extracted Blender executable SHA256 0dfe9af0f3e67643ecf15327fa5e14e7315f61d1a81afdcafe76a71b1918e2b4 exactly matches source cloud. [Debian package](https://packages.debian.org/trixie/blender), [official upstream sources](https://github.com/microsoft/Microsoft-Rocketbox/tree/0943055db6ec570bcef9f2c8b41c9e5467c808f9/Assets/Avatars/Adults/Male_Adult_01).

On CI existing Ubuntu runner, use public Debian container, no paid service or secret mounts; `debian:trixie-slim` tag may update dependencies but exact executable and final output checks **must pass**, otherwise stop. Example (run only after root permits dispatch, no workflow here):

```sh
RECIPE="$PWD/qa/source-fixtures/r21-avatar-walk/reproduction"
TMP_ASSETS="$(mktemp -d)"
docker run --rm --platform linux/amd64 -v "$RECIPE:/recipe:ro" -v "$TMP_ASSETS:/out" debian:trixie-slim sh -euc '
  apt-get update
  apt-get install --no-install-recommends -y ca-certificates python3 python3-numpy=1:2.2.4+ds-1 blender=4.3.2+dfsg-2 blender-data=4.3.2+dfsg-2
  python3 /recipe/reproduce_assets.py --out-dir /out
'
```

R2 explicitly installs NumPy 2.2.4 (the exact source cloud Blender Python package); the previous no-install-recommends CI omitted NumPy and Blender failed before export. The embedded Python/FBX/glTF preflight and full subprocess error output now reveal a precise blocker if there is another failure. No credential, token, account, billing, or GitHub Actions secret needed. Docker receives only recipe and output folders. Frozen 186,830-byte R21-Walk.tres encoded as four 16,388-character zlib/base64 chunks, decoded and exact hash checked; no animation training or regeneration. Blender script is the original R16 export recipe; same geometry digest and exact GLB byte SHA expected. A fresh local export reproduced exact GLB with Blender 4.3.2. If deps vary, exact output rejects before staging; do not relax hashes. If successful, copy the two binary files into a **temporary clone of the QA-only source overlay** under `native/assets/avatar-r21/`, leave original `R21-receipt.json` and `LICENSE.md` from QA overlay, then run the stage.py from that temporary QA fixture to append assets to already verified canonical R5 native stage. Never overwrite A94 or canonical 815 resources. Keep `R21-reproduction.json` separately as CI evidence. Then root can run actual R5 world diagnostic when terrain source gate allows. Native render not tested by recipe.
