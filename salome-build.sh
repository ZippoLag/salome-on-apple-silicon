#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# salome-build.sh  –  Build the Salome-only Docker image.
#
# Run once. Re-run any time you change Dockerfile.salome or want a different
# version of Salome (just swap the salome.tar.gz file and rebuild).
#
# Usage:  ./salome-build.sh
# ─────────────────────────────────────────────────────────────────────────────
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
IMAGE="salome:latest"
DOCKERFILE="${SCRIPT_DIR}/Dockerfile.salome"

echo "==> Build context: ${SCRIPT_DIR}"

if [ ! -f "${DOCKERFILE}" ]; then
    echo "ERROR: Dockerfile.salome not found in ${SCRIPT_DIR}"
    exit 1
fi

if [ ! -f "${SCRIPT_DIR}/salome.tar.gz" ]; then
    echo "ERROR: salome.tar.gz not found in ${SCRIPT_DIR}"
    echo ""
    echo "  Download a Salome binary from:"
    echo "  https://www.salome-platform.org/downloads/current-version"
    echo "  → choose 'Universal Linux' for any 9.x or later release"
    echo "  Rename the downloaded file to salome.tar.gz and place it here."
    exit 1
fi

echo "==> Building image: ${IMAGE}"
echo "    This takes 5–10 min on first run (mostly extracting Salome)."
echo ""

docker build \
    --platform linux/amd64 \
    -f "${DOCKERFILE}" \
    -t "${IMAGE}" \
    "${SCRIPT_DIR}"

echo ""
echo "==> Build complete.  Image: ${IMAGE}"
echo "    Run:  ./salome-run.sh"
