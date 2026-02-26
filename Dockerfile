# syntax=docker/dockerfile:1
# ──────────────────────────────────────────────────────────────────────────────
# Salome-only image — run Salome on macOS Apple Silicon via noVNC
#
# What this gives you:
#   A full Linux desktop (Xfce4) accessible from any browser, with Salome
#   ready to launch. No OpenFOAM, Elmer, or other CFD tools included.
#
# How to connect once the container is running:
#   Browser (easiest): http://localhost:6080/vnc.html  → click Connect
#   VNC client:        vnc://localhost:5901             (no password)
#
# Prerequisites — download Salome manually (their server blocks bots):
#   1. Register at https://www.salome-platform.org/downloads/current-version
#   2. Download the Universal Linux binary for the version you want (any 9.x
#      or later works; pick "Universal Linux" for maximum compatibility)
#   3. Rename the file to salome.tar.gz and place it next to this Dockerfile
# ──────────────────────────────────────────────────────────────────────────────
FROM ubuntu:20.04

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=UTC

# ── Base system ───────────────────────────────────────────────────────────────
# Ubuntu 20.04 (Focal) is used here because Salome 9.x Universal Linux
# binaries ship their own Python and most dependencies, so any reasonably
# modern Ubuntu base works. 20.04 has longer LTS support than 18.04.
RUN apt-get update && apt-get install -y \
    wget curl ca-certificates \
    python3 python3-pip \
    # X11 / GL libraries Salome links against at runtime
    libgl1-mesa-glx libgl1-mesa-dri libglu1-mesa \
    libxrender1 libxcursor1 libxft2 libxinerama1 \
    libxt6 libxmu6 libxi6 libxss1 libxtst6 \
    libxkbcommon-x11-0 libdbus-1-3 libdbus-glib-1-2 \
    libxcb-icccm4 libxcb-image0 libxcb-keysyms1 \
    libxcb-randr0 libxcb-render-util0 libxcb-xinerama0 \
    libxcb-xkb1 libxkbcommon-x11-0 \
    # Fonts so Salome's Qt UI renders properly
    fonts-dejavu-core fonts-liberation \
    # Misc runtime libs Salome bundles expect
    libgomp1 libtbb2 \
    && rm -rf /var/lib/apt/lists/*

# ── Salome ───────────────────────────────────────────────────────────────────
# The tarball must be placed next to this Dockerfile and named salome.tar.gz
COPY salome.tar.gz /tmp/salome.tar.gz
RUN mkdir -p /opt/salome \
 && tar -xzf /tmp/salome.tar.gz -C /opt/salome --strip-components=1 \
 && rm /tmp/salome.tar.gz

# Make all launchers executable (some tarballs strip the execute bit)
RUN find /opt/salome -maxdepth 3 -name "salome"   -exec chmod +x {} \; \
 && find /opt/salome -name "*.py" -exec chmod +x {} \; \
 && find /opt/salome -name "*.sh" -exec chmod +x {} \; \
 && chmod -R a+rX /opt/salome

ENV PATH="/opt/salome:${PATH}"
# Software rendering — required on Apple Silicon / Rosetta (no GPU passthrough)
ENV LIBGL_ALWAYS_SOFTWARE=1
ENV MESA_GL_VERSION_OVERRIDE=3.3

# ── Desktop (Xfce4) ──────────────────────────────────────────────────────────
RUN apt-get update && apt-get install -y \
    xfce4 xfce4-terminal \
    mesa-utils x11-apps x11-utils x11-xserver-utils \
    dbus-x11 xauth \
    --no-install-recommends \
 && rm -rf /var/lib/apt/lists/*

# ── VNC (TigerVNC) — port 5901 ───────────────────────────────────────────────
RUN apt-get update && apt-get install -y \
    tigervnc-standalone-server tigervnc-common \
    --no-install-recommends \
 && rm -rf /var/lib/apt/lists/*

# ── noVNC — port 6080 (browser access, nothing to install on your Mac) ───────
RUN apt-get update && apt-get install -y \
    novnc websockify \
    --no-install-recommends \
 && rm -rf /var/lib/apt/lists/*

# ── Application menu entry ────────────────────────────────────────────────────
RUN mkdir -p /usr/share/applications \
 && cat > /usr/share/applications/salome.desktop << 'EOF'
[Desktop Entry]
Version=1.0
Type=Application
Name=Salome
Comment=Geometry, meshing and simulation platform
Exec=bash -c "LIBGL_ALWAYS_SOFTWARE=1 MESA_GL_VERSION_OVERRIDE=3.3 salome"
Icon=applications-engineering
Terminal=false
Categories=Science;Engineering;
EOF

# ── VNC startup script ────────────────────────────────────────────────────────
RUN mkdir -p /etc/vnc && cat > /etc/vnc/xstartup << 'EOF'
#!/bin/bash
export LIBGL_ALWAYS_SOFTWARE=1
export MESA_GL_VERSION_OVERRIDE=3.3
unset SESSION_MANAGER
unset DBUS_SESSION_BUS_ADDRESS
exec startxfce4
EOF
RUN chmod +x /etc/vnc/xstartup

# ── Runtime user ─────────────────────────────────────────────────────────────
RUN apt-get update && apt-get install -y gosu && rm -rf /var/lib/apt/lists/*

RUN useradd -m -s /bin/bash salome \
 && mkdir -p /home/salome/projects \
 && chown -R salome:salome /home/salome

# Desktop shortcut
RUN mkdir -p /home/salome/Desktop \
 && cp /usr/share/applications/salome.desktop /home/salome/Desktop/ \
 && chmod +x /home/salome/Desktop/salome.desktop \
 && chown -R salome:salome /home/salome/Desktop

# Xfce session
RUN echo "startxfce4" > /home/salome/.xsession \
 && chmod +x /home/salome/.xsession \
 && chown salome:salome /home/salome/.xsession

EXPOSE 5901 6080

# ── Entrypoint: start VNC + noVNC then drop into a shell ─────────────────────
COPY <<'ENTRYPOINT_SH' /usr/local/bin/entrypoint.sh
#!/bin/bash

# Align UID/GID with the Mac host user so bind-mounted files are writable
if [ -n "$HOST_USER_ID" ] && [ "$HOST_USER_ID" != "$(id -u salome)" ]; then
    usermod -u "$HOST_USER_ID" salome 2>/dev/null || true
fi
if [ -n "$HOST_USER_GID" ] && [ "$HOST_USER_GID" != "$(id -g salome)" ]; then
    groupmod -g "$HOST_USER_GID" salome 2>/dev/null || true
fi
chown -R salome:salome /home/salome 2>/dev/null || true

# ── VNC ──────────────────────────────────────────────────────────────────────
VNC_DIR=/home/salome/.vnc
mkdir -p "$VNC_DIR"
cp /etc/vnc/xstartup "$VNC_DIR/xstartup"
chmod +x "$VNC_DIR/xstartup"
chown -R salome:salome "$VNC_DIR"
rm -f /tmp/.X1-lock /tmp/.X11-unix/X1 2>/dev/null || true

gosu salome vncserver :1 \
    -geometry "${VNC_GEOMETRY:-1440x900}" \
    -depth 24 \
    -localhost no \
    -SecurityTypes None \
    --I-KNOW-THIS-IS-INSECURE \
    2>&1 | sed 's/^/[VNC]  /' || echo "[VNC]  WARNING: vncserver failed to start"

# ── noVNC ─────────────────────────────────────────────────────────────────────
websockify --daemon --web=/usr/share/novnc 6080 localhost:5901 \
    2>&1 | sed 's/^/[noVNC] /' || echo "[noVNC] WARNING: websockify failed to start"

echo ""
echo "╔══════════════════════════════════════════════════════════════════╗"
echo "║  Salome desktop is ready                                         ║"
echo "║                                                                  ║"
echo "║  ① BROWSER — open in Safari or Chrome (easiest):                ║"
echo "║     http://localhost:6080/vnc.html                               ║"
echo "║     Click 'Connect' — no password needed                         ║"
echo "║                                                                  ║"
echo "║  ② VNC client — Finder → Go → Connect to Server (⌘K):           ║"
echo "║     vnc://localhost:5901   (no password)                         ║"
echo "║                                                                  ║"
echo "║  In the desktop: click the Salome icon, or open a terminal       ║"
echo "║  and type:  salome                                               ║"
echo "║                                                                  ║"
echo "║  Your project files are at: ~/projects  (mounted from your Mac)  ║"
echo "║  Press Ctrl-C in this terminal to stop the container.            ║"
echo "╚══════════════════════════════════════════════════════════════════╝"
echo ""

exec gosu salome "$@"
ENTRYPOINT_SH
RUN chmod +x /usr/local/bin/entrypoint.sh

WORKDIR /home/salome/projects
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["/bin/bash", "-l"]
