# SPDX-FileCopyrightText: © 2026 Nfrastack <code@nfrastack.com>
#
# SPDX-License-Identifier: MIT

ARG \
    BASE_IMAGE

FROM ${BASE_IMAGE}

LABEL \
        org.opencontainers.image.title="Uptime Kuma" \
        org.opencontainers.image.description="Service availability and monitoring platform" \
        org.opencontainers.image.url="https://hub.docker.com/r/nfrastack/uptimekuma" \
        org.opencontainers.image.documentation="https://github.com/nfrastack/container-uptimekuma/blob/main/README.md" \
        org.opencontainers.image.source="https://github.com/nfrastack/container-uptimekuma.git" \
        org.opencontainers.image.authors="Nfrastack <code@nfrastack.com>" \
        org.opencontainers.image.vendor="Nfrastack <https://www.nfrastack.com>" \
        org.opencontainers.image.licenses="MIT"

COPY CHANGELOG.md /usr/src/container/CHANGELOG.md
COPY LICENSE /usr/src/container/LICENSE
COPY README.md /usr/src/container/README.md

ARG \
    UPTIMEKUMA_VERSION="2.5.9" \
    UPTIMEKUMA_REPO_URL="https://github.com/louislam/uptime-kuma" \
 \
    GIT_SHA
ENV \
    IMAGE_NAME="nfrastack/uptimekuma" \
    IMAGE_REPO_URL="https://github.com/nfrastack/container-uptimekuma/"

RUN echo "" && \
    set -a && \
    BUILD_ENV=" \
                10-nginx/ENABLE_NGINX=FALSE \
                10-nginx/NGINX_MODE=proxy \
                10-nginx/NGINX_PROXY_URL=http://localhost:[env:LISTEN_PORT] \
                10-nginx/NGINX_SITE_ENABLED=uptimekuma \
              " \
              && \
    UPTIMEKUMA_BUILD_DEPS_ALPINE=" \
                                        git \
                                        npm \
                                    " \
                                && \
    \
    UPTIMEKUMA_RUN_DEPS_ALPINE=" \
                                    chromium \
                                    jq \
                                    mariadb-client \
                                    nodejs \
                                    sqlite \
                                " \
                                && \

    nfx build log image && \
    nfx user add --uid 8080 --gid 8080 --group uptimekuma --home /dev/null --shell /sbin/nologin uptimekuma && \
    nfx package update && \
    nfx package upgrade && \
    nfx package install \
                        UPTIMEKUMA_BUILD_DEPS \
                        UPTIMEKUMA_RUN_DEPS \
                    && \
    eval "$(nfx build repo clone "${UPTIMEKUMA_REPO_URL}" "${UPTIMEKUMA_VERSION}")" && \
    cd "${GIT_REPO_SRC_UPTIME_KUMA}" && \
    nfx build assets src "${GIT_REPO_SRC_UPTIME_KUMA}" && \
    nfx build assets scripts && \
    mkdir -p /app && \
    if [ -f .npmrc ]; then cp .npmrc /app; fi && \
    cp package*.json /app && \
    npm ci && \
    npm run build && \
    npm run setup && \
    cp -R dist db extra server src /app/ && \
    cd /app/ && \
    npm ci --omit=dev && \
    chown -R uptimekuma:uptimekuma /app && \
    nfx build log add "Uptime Kuma" "${UPTIMEKUMA_VERSION}" "${UPTIMEKUMA_REPO_URL}" && \
    \
    nfx package remove \
                    UPTIMEKUMA_BUILD_DEPS \
                    && \
    \
    nfx package cleanup && \
    nfx build sbom snapshot && \
    rm -rf \
            /build-assets

COPY rootfs /

