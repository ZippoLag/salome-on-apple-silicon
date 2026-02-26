#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# salome-run.sh  –  Start Salome in a browser-accessible Linux desktop.
#
# Your Mac folder is mounted into the container at ~/projects so any files
# you save inside Salome are immediately available on your Mac and persist
# after the container stops.
#
# Usage:  ./salome-run.sh [projects-folder]
#   projects-folder  path on your Mac to mount as ~/projects
#                    defaults to ./projects  (created automatically)
#
# Connect options (shown again after the container starts):
#   Browser : http://localhost:6080/vnc.html  →  click Connect  (no password)
#   VNC     : vnc://localhost:5901            (no password)
#             macOS Finder → Go → Connect to Server (⌘K) → vnc://localhost:5901
#
# Resolution: change VNC_GEOMETRY below to match your screen, e.g. 1680x1050.
# To find your exact browser viewport size open the browser console and type:
#   window.innerWidth + "x" + window.innerHeight
#
# Fullscreen: press F11 (Fn+F11 on Mac keyboards) in the browser.
# To resize while running, open a terminal in the desktop and type:
#   xrandr --fb 1440x900
# ─────────────────────────────────────────────────────────────────────────────
set -e

IMAGE="salome:latest"
PROJECTS_DIR="${1:-${PWD}/projects}"
mkdir -p "${PROJECTS_DIR}"

# ── Check the image exists ────────────────────────────────────────────────────
if ! docker image inspect "${IMAGE}" &>/dev/null; then
    echo "ERROR: Image '${IMAGE}' not found."
    echo "  Run ./salome-build.sh first."
    exit 1
fi

echo "==> Projects folder: ${PROJECTS_DIR}"
echo "    (mounted as ~/projects inside the container)"
echo ""
echo "==> Starting Salome container..."
echo "    Wait for the banner, then open your browser at:"
echo "    http://localhost:6080/vnc.html"
echo ""
echo "    Press Ctrl-C here to stop."
echo ""

docker run --rm -it \
    --platform linux/amd64 \
    -e HOST_USER_ID="$(id -u)" \
    -e HOST_USER_GID="$(id -g)" \
    -e VNC_GEOMETRY="${VNC_GEOMETRY:-1440x900}" \
    -p 5901:5901 \
    -p 6080:6080 \
    -v "${PROJECTS_DIR}:/home/salome/projects" \
    "${IMAGE}" \
    bash -l

echo ""
echo "==> Container stopped. Your files are in: ${PROJECTS_DIR}"
