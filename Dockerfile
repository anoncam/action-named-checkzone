# Multi-stage Docker build for DNS zone validation
# Phase 1: Security & Foundation

# Use pinned Ubuntu LTS version for security and reproducibility
FROM ubuntu:24.04@sha256:99c35190e22d294cdace2783ac55effc69d32896daaa265f0bbedbcde4fbe3e5 AS base

# Metadata labels following OCI standards
LABEL maintainer="Gustavo Ramos"
LABEL description="Validates DNS zone files for RFC compliance using BIND tools"
LABEL version="2.0.0"
LABEL org.opencontainers.image.source="https://github.com/grramos/action-named-checkzone"
LABEL org.opencontainers.image.licenses="MIT"

# Set environment variables for non-interactive installation
ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8

# Security: Update base system and install required packages
# Install bind9-dnsutils (newer package name) and additional validation tools
RUN apt-get update && \
    apt-get upgrade -y && \
    apt-get install -y --no-install-recommends \
        bind9-dnsutils \
        bind9-host \
        dnsutils \
        ca-certificates \
        bash \
        coreutils \
        grep \
        sed \
        findutils \
        jq && \
    # Clean up apt cache to reduce image size
    apt-get clean && \
    rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*

# Security: Create non-root user for running the validation
RUN groupadd -g 1000 validator && \
    useradd -u 1000 -g validator -m -s /bin/bash validator && \
    mkdir -p /workspace && \
    chown -R validator:validator /workspace

# Set working directory
WORKDIR /workspace

# Copy validation scripts with appropriate permissions
COPY --chown=validator:validator scripts/ /usr/local/bin/
COPY --chown=validator:validator docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh

# Make scripts executable
RUN chmod +x /usr/local/bin/*.sh

# Security: Switch to non-root user
USER validator

# Set the entrypoint
ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
