#!/bin/sh
# Boot step 3: build frontend assets — once, guarded. public/build lives in the
# Mutagen volume (in mutagen.ignore, regenerable), so it survives restarts but
# is absent on a cold boot / fresh clone. Rebuild only when it's missing.
set -eu
cd /app

if [ -f package.json ] && [ ! -d public/build ]; then
  echo "[30-assets] installing node deps and building assets..."
  pnpm install
  pnpm run build
else
  echo "[30-assets] assets present (or no package.json), skipping"
fi
