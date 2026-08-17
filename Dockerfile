# syntax=docker/dockerfile:1

# Build DeepSeek Harness from LOCAL source code supplied by docker-compose
# as the named build context "dsh_source".
#
# No git clone.
# No npm install -g @deepseek-ai/dsh.
FROM node:24-bookworm AS builder

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        python3 \
        make \
        g++ \
    && rm -rf /var/lib/apt/lists/*

RUN corepack enable

WORKDIR /opt/deepseek-harness

# Copies exactly the local source tree pointed to by HARNESS_SOURCE_PATH
# in docker-compose.yml.
COPY --from=dsh_source / /opt/deepseek-harness/

RUN pnpm install --frozen-lockfile
RUN pnpm run build


FROM node:24-bookworm AS runtime

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        git \
    && rm -rf /var/lib/apt/lists/* \
    && corepack enable \
    && corepack prepare pnpm@11.7.0 --activate

ENV DSH_TELEMETRY_DISABLED=1 \
    DSH_TELEMETRY_MODE=DISABLED \
    DSH_SOURCE_DIR=/opt/deepseek-harness

COPY --from=builder --chown=node:node \
    /opt/deepseek-harness \
    /opt/deepseek-harness

RUN mkdir -p /home/node/.dsh /project \
    && chown -R node:node /home/node/.dsh /project

COPY --chown=node:node entrypoint.sh /usr/local/bin/dsh-entrypoint
RUN chmod 0555 /usr/local/bin/dsh-entrypoint

USER node
WORKDIR /project

EXPOSE 3080

ENTRYPOINT ["/usr/local/bin/dsh-entrypoint"]
