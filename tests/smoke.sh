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

# The image carries its own health check: the static Go binary
# /usr/local/bin/healthcheck in exec form (podman-compose would wrap a compose
# health check in /bin/sh, which distroless does not have).
health=$(docker inspect --format '{{json .Config.Healthcheck.Test}}' "$image")
echo "health check: $health"
if [[ $health != '["CMD","/usr/local/bin/healthcheck"]' ]]; then
  echo "::error::unexpected HEALTHCHECK $health" >&2
  exit 1
fi

# Run the binary against a throwaway HTTP server (node from the same image)
# answering with the given status. EverShop itself needs PostgreSQL.
port=39000
probe() {
  local status=$1 name="healthcheck-target-$1" rc=0
  docker run -d --rm --name "$name" --network host --entrypoint /nodejs/bin/node "$image" -e \
    "require('http').createServer((q, s) => { s.statusCode = $status; s.end(); }).listen($port, '127.0.0.1')" \
    > /dev/null
  for _ in $(seq 20); do
    docker run --rm --network host --entrypoint /nodejs/bin/node "$image" -e \
      "require('net').connect($port, '127.0.0.1').on('connect', () => process.exit(0)).on('error', () => process.exit(1))" \
      && break
    sleep 0.5
  done
  docker run --rm --network host --entrypoint /usr/local/bin/healthcheck "$image" \
    -url "http://127.0.0.1:$port/" || rc=$?
  docker stop "$name" > /dev/null
  return "$rc"
}
probe 200 || { echo "::error::healthcheck failed against a healthy server" >&2; exit 1; }
if probe 503; then
  echo "::error::healthcheck passed against a server answering 503" >&2
  exit 1
fi
echo "healthcheck binary: ok"
