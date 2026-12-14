#!/usr/bin/env bash
# Smoke test: node runs, the installed EverShop matches VERSION and the
# storefront/admin build output exists. (Starting EverShop needs PostgreSQL.)
# Usage: tests/smoke.sh <image> <version>
set -euo pipefail

image=$1
version=$2

# The image entrypoint is node, so the arguments go straight to it.
installed=$(docker run --rm "$image" -p \
  "require('/app/node_modules/@evershop/evershop/package.json').version")
echo "EverShop $installed"
if [[ $installed != "$version" ]]; then
  echo "::error::image contains EverShop $installed, VERSION says $version" >&2
  exit 1
fi

docker run --rm "$image" -e \
  "process.exit(require('fs').existsSync('/app/.evershop/build') ? 0 : 1)" \
  || { echo "::error::/app/.evershop/build missing (evershop build did not run)" >&2; exit 1; }
