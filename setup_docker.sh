#!/usr/bin/env bash
# Build the gem5 dev image and start a shell in it with this gem5 folder
# mounted at /workspace/gem5. The container user has the host's UID/GID, so
# everything created inside is owned by you on the host.
#
# Two stages:
#   1. gem5's own util/dockerfiles/ubuntu-26.04_all-dependencies (unmodified),
#      built with the proxy passed as build args.
#   2. ./Dockerfile on top of it: proxy ENV + host-matching user.

set -e

BASE_IMAGE="gem5-ubuntu-26.04-all-dependencies"
IMAGE_NAME="gem5-dev"
GEM5_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE_DIR="$GEM5_DIR/util/dockerfiles/ubuntu-26.04_all-dependencies"

# apt in the base image needs the ECE proxy (same one as the Dockerfile ENV).
PROXY=http://proxy1.ece.umn.edu:3128/
PROXY_ARGS=(--build-arg "http_proxy=$PROXY" --build-arg "https_proxy=$PROXY")

docker build "${PROXY_ARGS[@]}" -t "$BASE_IMAGE" "$BASE_DIR"

# The dev layer needs no files from the repo, so use an empty build context
# instead of sending the whole gem5 tree to the Docker daemon.
CONTEXT="$(mktemp -d)"
trap 'rmdir "$CONTEXT"' EXIT

docker build \
    --build-arg BASE="$BASE_IMAGE" \
    --build-arg HOST_UID="$(id -u)" \
    --build-arg HOST_GID="$(id -g)" \
    -t "$IMAGE_NAME" \
    -f "$GEM5_DIR/Dockerfile" "$CONTEXT"

docker run -it --rm \
    -v "$GEM5_DIR":/workspace/gem5 \
    "$IMAGE_NAME" /bin/bash
