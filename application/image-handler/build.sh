#!/usr/bin/env bash

set -euo pipefail

  ARCH="${ARCH:-arm64}"
  SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  SRC_DIR="${SCRIPT_DIR}/image-handler"
  OUT_DIR="${OUT_DIR:-$(git rev-parse --show-toplevel)/build}"
  COMMIT="${COMMIT:-$(git rev-parse --short HEAD)}"
  ZIP="${OUT_DIR}/image-handler-${COMMIT}.zip"

  cd "${SRC_DIR}"

  echo ">> Installing dependencies (npm ci)"
  npm ci

  echo ">> Bundling with esbuild"
  rm -rf dist
  npx esbuild index.ts --bundle --platform=node --target=node24 \
    --external:sharp --outfile=dist/index.js

  echo ">> Installing sharp for linux/${ARCH}"
  SHARP_VERSION=$(node -p "require('./package-lock.json').packages['node_modules/sharp'].version")
  echo '{ "private": true }' > dist/package.json
  (cd dist && npm install --no-package-lock --os=linux --cpu="${ARCH}" --libc=glibc \
    --include=optional "sharp@${SHARP_VERSION}")

  echo ">> Zipping"
  mkdir -p "${OUT_DIR}"
  rm -f "${ZIP}"
  (cd dist && zip -qr "${ZIP}" .)

  echo ">> Built ${ZIP}"
