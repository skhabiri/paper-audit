# paper-audit in a container: the same audit.sh, isolated from the rest of the host.
# Design: docs/docker-design.md. Build: docker build -t paper-audit .  Run: ./docker-audit.sh <paper> [options]
# This image contains no credentials. Each user passes their own ANTHROPIC_API_KEY at run time.
ARG UV_VERSION=0.13.10
FROM ghcr.io/astral-sh/uv:${UV_VERSION} AS uv

FROM node:22-bookworm-slim
LABEL org.opencontainers.image.source="https://github.com/skhabiri/paper-audit" \
      org.opencontainers.image.description="paper-audit: audit an AI paper's claims with Claude Code. No credentials inside; pass your own at run time." \
      org.opencontainers.image.licenses="MIT"
ARG CLAUDE_CODE_VERSION=2.1.346

# Tools audit.sh, L1 and the runbooks call; poppler-utils (pdftoppm) lets the agent read PDFs. No CUDA toolkit: PyTorch/JAX wheels bring their own CUDA runtime.
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      bash ca-certificates curl git unzip tar gzip xz-utils openssh-client rsync less procps poppler-utils time \
 && rm -rf /var/lib/apt/lists/*

# uv, pinned (Python environments for L2/L3; uv downloads each paper's Python itself).
COPY --from=uv /uv /uvx /usr/local/bin/

# Claude Code, pinned.
RUN npm install -g "@anthropic-ai/claude-code@${CLAUDE_CODE_VERSION}" && npm cache clean --force

# A non-root user. Its folders are world-writable so `--user <host uid>` (used on Linux) can write to them too.
RUN userdel -r node && useradd -m -u 1000 -s /bin/bash auditor \
 && mkdir -p /home/auditor/.claude /home/auditor/.cache/uv /home/auditor/venvs /audit/papers /input \
 && chown -R auditor:auditor /home/auditor /audit \
 && chmod 1777 /home/auditor /home/auditor/.claude /home/auditor/.cache /home/auditor/.cache/uv \
               /home/auditor/venvs /audit/papers

ENV HOME=/home/auditor \
    CLAUDE_CONFIG_DIR=/home/auditor/.claude \
    UV_CACHE_DIR=/home/auditor/.cache/uv \
    UV_PYTHON_INSTALL_DIR=/home/auditor/.cache/uv/python \
    UV_LINK_MODE=copy \
    PAPER_AUDIT_IN_DOCKER=1

# The audit itself: script, rules, level instructions, template, runbooks. papers/ is mounted at run time.
COPY --chown=auditor:auditor audit.sh CLAUDE.md LICENSE README.md /audit/
COPY --chown=auditor:auditor levels /audit/levels
COPY --chown=auditor:auditor template /audit/template
COPY --chown=auditor:auditor compute /audit/compute
COPY --chown=auditor:auditor docker-entrypoint.sh /audit/docker-entrypoint.sh
COPY gpu-check.sh /usr/local/bin/gpu-check

USER auditor
WORKDIR /audit
# Runs audit.sh, or a program given as the first argument (for example a cloud pod's start command).
ENTRYPOINT ["/audit/docker-entrypoint.sh"]
