# EverShop on a distroless Node.js runtime.
#
# Same approach as the official evershop/evershop image (install the released
# npm package, run "evershop build"), but on Node 22 instead of the end-of-life
# Node 20, and with a runtime stage without shell or package manager.
# Both stages are Debian (glibc), so the prebuilt sharp/libvips binaries work.
#
# VERSION is the EverShop version from the VERSION file (e.g. 2.4.0):
#   podman build --build-arg VERSION=$(cat VERSION) -t evershop-distroless .
ARG VERSION

FROM docker.io/library/node:26.15-trixie-slim AS build
ARG VERSION
WORKDIR /app
COPY package.json ./
# --save-exact: a rebuild never pulls a newer EverShop than VERSION.
RUN test -n "$VERSION" || { echo "build with --build-arg VERSION=\$(cat VERSION)" >&2; exit 1; } \
 && npm install "@evershop/evershop@${VERSION}" --save-exact --no-audit --no-fund \
 && node node_modules/@evershop/evershop/dist/bin/evershop.js build \
 && mkdir -p media public config themes extensions \
 && npm cache clean --force

FROM gcr.io/distroless/nodejs22-debian13
WORKDIR /app
# EverShop starts its cron and event processes with spawn('node', ...).
ENV PATH=/nodejs/bin:/usr/local/bin:/usr/bin:/bin \
    NODE_ENV=production \
    SUPPRESS_NO_CONFIG_WARNING=true
COPY --from=build /app /app
EXPOSE 3000
# The image entrypoint is /nodejs/bin/node.
CMD ["node_modules/@evershop/evershop/dist/bin/evershop.js", "start"]
