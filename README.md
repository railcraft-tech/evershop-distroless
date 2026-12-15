# evershop-distroless

[EverShop](https://github.com/evershopcommerce/evershop) on a distroless Node.js 22 runtime.
Same recipe as the official `evershop/evershop` image — install the released npm package
`@evershop/evershop` and run `evershop build` — but on Node 22 (the official image uses the
end-of-life Node 20) and with a runtime stage (`gcr.io/distroless/nodejs22-debian13`) without
shell or package manager. Both stages are Debian/glibc, so the prebuilt `sharp`/libvips binaries
work.

```sh
podman pull ghcr.io/railcraft-tech/evershop-distroless:2.4.0
```

- Application in `/app`, listens on port `3000`, entrypoint `/nodejs/bin/node`,
  command `node_modules/@evershop/evershop/dist/bin/evershop.js start`.
- Configure it with EverShop's environment variables (`DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`,
  `DB_PASSWORD`, `DB_SSLMODE`, `JWT_*_SECRET`, …); it needs PostgreSQL.
- Uploads go to `/app/media` — mount a volume there.
- Built-in `HEALTHCHECK`: `/usr/local/bin/healthcheck`, a static Go binary
  ([`healthcheck/`](healthcheck/), built and tested in its own stage) that sends `GET
  http://127.0.0.1:3000/` and is healthy below status 500 (every 30 s, 60 s start period).
  Options: `-url`, `-timeout`. There is no shell, so do not define a health check in compose —
  podman-compose up to 1.3.x wraps even `CMD` checks in `/bin/sh -c`. Images are published with
  Docker media types because podman ignores `HEALTHCHECK` in OCI images.

## Tags

Built from the EverShop version in [`VERSION`](VERSION):

| Tag | Meaning |
|---|---|
| `2.4.0` | EverShop 2.4.0 |
| `2.4` | newest 2.4.x published from this repository |
| `2` | newest 2.x published from this repository |
| `latest` | the current `main` build |

Images are rebuilt weekly without cache and the tags are overwritten, so fixes in the base images
and in EverShop's (not locked) npm dependencies arrive under the same tags. Pin a digest if you
need a fixed image.

## Updating

Edit `VERSION`, push to `main`. The [`image`](.github/workflows/image.yml) workflow builds the image,
runs [`tests/smoke.sh`](tests/smoke.sh) and publishes it to GHCR. Branches and pull requests are
built and tested, never published.

Local build (several minutes, ~2 GB RAM for webpack):

```sh
podman build --build-arg VERSION=$(cat VERSION) -t evershop-distroless .
tests/smoke.sh evershop-distroless "$(cat VERSION)"   # uses docker; alias docker=podman works
```

## Licence

The files in this repository are MIT-licensed. The image contains EverShop, licensed under
**GPL-3.0** — its source is the upstream repository at the tag matching `VERSION`
(<https://github.com/evershopcommerce/evershop>) — plus Node.js, the npm dependencies and the
distroless base, each under its own licence.
