#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp dist/main.js dist/upgrades.js dist/terrain-detail.js dist/soft.js dist/data.js dist/plants.js dist/crops-v4.js "$tmp/"
cp -r dist/vendor "$tmp/"
cp tests/smoke-template.mjs "$tmp/test.mjs"
printf '{"type":"module"}\n' > "$tmp/package.json"
sed -i "s/from 'three'/from '.\/vendor\/three.module.js'/g" "$tmp/main.js" "$tmp/upgrades.js" "$tmp/terrain-detail.js" "$tmp/soft.js"
sed -i "s/from 'three'/from '.\/three.module.js'/g" "$tmp/vendor/OrbitControls.js" "$tmp/vendor/HDRLoader.js"
sed -i "s/from 'three'/from '..\/three.module.js'/g" "$tmp/vendor/loaders/GLTFLoader.js" "$tmp/vendor/utils/BufferGeometryUtils.js"
node "$tmp/test.mjs"
