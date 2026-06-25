# Docker container for building Pebble watch apps using Core Devices pebble-tool
# https://github.com/coredevices/pebble-tool

FROM debian:bookworm-slim

ARG PEBBLE_TOOL_VERSION=5.0.38
ARG PEBBLE_SDK_VERSION=latest
# Bust Docker layer cache for SDK installs (pass date/SHA in scheduled CI builds)
ARG SDK_REFRESH=1

LABEL org.opencontainers.image.title="Core Devices Pebble Tool"
LABEL org.opencontainers.image.description="Docker container for building Pebble watch apps (latest Pebble SDK, pebble-tool 5.0.x)"
LABEL org.opencontainers.image.source="https://github.com/skylord123/docker-coredevices-pebble-tool"

# Install system dependencies (aligned with https://developer.repebble.com/sdk/)
RUN apt-get update && apt-get install -y --no-install-recommends \
    python3 \
    python3-pip \
    python3-venv \
    nodejs \
    npm \
    libsdl2-2.0-0 \
    libglib2.0-0 \
    libpixman-1-0 \
    zlib1g \
    libsndio7.0 \
    libfdt1 \
    libfreetype6 \
    curl \
    git \
    make \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Create a non-root user for installation
RUN useradd -m -d /home/pebble -s /bin/bash pebble

# Switch to pebble user for installation
USER pebble
WORKDIR /home/pebble

# Install uv (Python package installer)
RUN curl -LsSf https://astral.sh/uv/install.sh | sh

# Add uv to PATH
ENV PATH="/home/pebble/.local/bin:${PATH}"

# Install pebble-tool (includes all dependencies like pypkjs, sh, etc.)
RUN uv tool install "pebble-tool==${PEBBLE_TOOL_VERSION}"

# Install and verify SDK in one layer (pebble-tool auto-activates on install;
# see coredevices/pebble-tool pebble_tool/sdk/manager.py install_from_url).
# https://developer.repebble.com/sdk/
RUN echo "SDK refresh: ${SDK_REFRESH}" && \
    pebble sdk install "${PEBBLE_SDK_VERSION}" && \
    pebble --version && \
    pebble sdk list && \
    pebble --version | grep -qE 'Pebble Tool v5\.0\.(2[3-9]|[3-9][0-9])' && \
    LATEST=$(curl -fsSL "https://sdk.repebble.com/v1/files/sdk-core/latest?channel=" | python3 -c "import sys,json; print(json.load(sys.stdin)['version'])") && \
    ACTIVE=$(pebble --version | sed -n 's/.*active SDK: v\([0-9.]*\).*/\1/p') && \
    test "$LATEST" = "$ACTIVE" && \
    echo "$ACTIVE" > /home/pebble/sdk-version

# Make the SDK and tools accessible by all users
# This allows running with --user flag for CI environments
USER root
RUN chmod -R a+rwX /home/pebble/.local/share/pebble-sdk && \
    chmod -R a+rX /home/pebble/.local && \
    chmod a+r /home/pebble/sdk-version

LABEL io.pebble.sdk.version="see /home/pebble/sdk-version"

# Add entrypoint script
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# Switch back to pebble user as default
USER pebble

# Set the working directory for builds
WORKDIR /pebble

ENTRYPOINT ["/entrypoint.sh"]
CMD ["pebble", "build"]
