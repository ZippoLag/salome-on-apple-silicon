# Salome on macOS Apple Silicon

Run [Salome](https://www.salome-platform.org/) — the open-source geometry modelling and meshing platform — on any Mac with Apple Silicon (M1/M2/M3/M4), using Docker and a browser-based desktop. No X11, no XQuartz, no native install required.

![Salome running in a browser via noVNC](https://www.salome-platform.org/@@site-logo/salome-platform-logo2.png)

---

## What this is

Salome is a Linux application and does not run natively on macOS. This project wraps it in a Docker container with a lightweight Linux desktop (Xfce4) and serves that desktop directly to your browser via [noVNC](https://novnc.com/). You interact with Salome exactly as you would on a Linux workstation, from any browser tab on your Mac.

Your project files live on your Mac (not inside the container), so nothing is lost when you stop the container.

---

## Prerequisites

**1. Docker Desktop**
Download and install from [docker.com/products/docker-desktop](https://www.docker.com/products/docker-desktop/). Once installed, open it and go to **Settings → Resources → Advanced** and set the **Virtual disk limit** to at least **30 GB** (Salome's tarball and image layers need room).

**2. A Salome binary tarball**
Salome's download server blocks automated downloads, so you need to get it manually:

1. Go to [salome-platform.org/downloads/current-version](https://www.salome-platform.org/downloads/current-version)
2. Register for a free account if prompted
3. Download the **Universal Linux** binary for any **9.x or later** release
4. Rename the downloaded file to exactly **`salome.tar.gz`**
5. Place it in the same folder as these scripts

**3. These three files** (from this repo) in the same folder as `salome.tar.gz`:
```
your-folder/
├── Dockerfile.salome
├── salome-build.sh
├── salome-run.sh
└── salome.tar.gz       ← you provide this
```

---

## Setup (one time)

Make the scripts executable:
```bash
chmod +x salome-build.sh salome-run.sh
```

Build the Docker image:
```bash
./salome-build.sh
```

This takes **5–10 minutes** on first run — mostly extracting the Salome tarball and installing the desktop. Docker caches every step, so if you rebuild (e.g. to try a different Salome version), only changed steps are re-run.

---

## Running Salome

```bash
./salome-run.sh
```

Wait for this banner to appear in your terminal:

```
╔══════════════════════════════════════════════════════════════════╗
║  Salome desktop is ready                                         ║
║                                                                  ║
║  ① BROWSER — open in Safari or Chrome (easiest):                ║
║     http://localhost:6080/vnc.html                               ║
║     Click 'Connect' — no password needed                         ║
...
```

Then open **[http://localhost:6080/vnc.html](http://localhost:6080/vnc.html)** in Safari or Chrome and click **Connect**. You will see a full Linux desktop with a Salome icon on the Desktop and in the Applications menu under Science/Engineering.

To stop the container, press **Ctrl-C** in the terminal where you ran `salome-run.sh`.

---

## Connecting

Two options — both work without a password:

**① Browser (recommended)**
```
http://localhost:6080/vnc.html  →  click Connect
```
Works in Safari, Chrome, Firefox. No client software needed.

**② VNC client**
```
vnc://localhost:5901
```
macOS: Finder → Go → Connect to Server (⌘K) → type `vnc://localhost:5901` → Connect.
Or use [RealVNC Viewer](https://www.realvnc.com/en/connect/download/viewer/) (free).

---

## Your project files

By default, the folder `./projects/` next to the script is mounted as `~/projects` inside the container. Save your Salome studies there and they will persist on your Mac after the container stops.

To use a different folder:
```bash
./salome-run.sh /path/to/your/folder
```

---

## Adjusting the desktop resolution

**Change resolution while running** — open a terminal inside the desktop and type:
```bash
xrandr --fb 1680x1050
```
Common sizes: `1280x800`, `1440x900`, `1680x1050`, `1920x1080`, `1920x1200`.

**Change the default resolution** — edit this line in `salome-run.sh`:
```bash
-e VNC_GEOMETRY="${VNC_GEOMETRY:-1440x900}" \
```

**Or pass it at launch:**
```bash
VNC_GEOMETRY=1680x1050 ./salome-run.sh
```

**Find your exact browser viewport size** — open the browser console (⌘+Option+J) and type:
```javascript
window.innerWidth + "x" + window.innerHeight
```
Use that value as your `VNC_GEOMETRY`.

---

## Fullscreen

Press **F11** (or **Fn+F11** on Mac keyboards) to make the browser fullscreen and hide browser chrome. In Safari: View → Enter Full Screen. Click the small arrow tab on the left edge of the noVNC toolbar to hide it.

---

## Upgrading Salome

To try a newer Salome release:
1. Download the new tarball from [salome-platform.org](https://www.salome-platform.org/downloads/current-version)
2. Rename it to `salome.tar.gz`, replacing the old one
3. Run `./salome-build.sh` again — Docker will only rebuild the Salome extraction step and onwards

---

## How it works

```
Your Mac (Apple Silicon)
└── Docker Desktop  (runs linux/amd64 via Rosetta 2)
    └── Ubuntu 20.04 container
        ├── Salome  (/opt/salome)
        ├── Xfce4 desktop
        ├── TigerVNC server  (port 5901)
        └── noVNC + websockify  (port 6080)
              ↑
         browser on your Mac
         http://localhost:6080/vnc.html
```

Salome uses Mesa's software renderer (`LIBGL_ALWAYS_SOFTWARE=1`) because Docker on Apple Silicon has no GPU passthrough. Performance is adequate for modelling and meshing work — not as fast as a native GPU, but perfectly usable.

---

## Troubleshooting

**Browser shows a blank screen or "Cannot connect"**
The container may still be starting. Wait for the banner in the terminal, then refresh the browser tab.

**Salome crashes on launch**
Open a terminal in the desktop and run `salome` directly to see the error output. The most common cause is a missing system library — check the output for `error while loading shared libraries`.

**"No space left on device" during build**
Docker Desktop's virtual disk is full. Go to Docker Desktop → Settings → Resources → Advanced, increase the **Virtual disk limit**, then run:
```bash
docker system prune -a   # clears unused images and cache
./salome-build.sh
```

**Container starts but port 6080 is already in use**
Another process is using port 6080. Either stop it, or edit `salome-run.sh` to map a different port, e.g. `-p 6081:6080`, then connect to `http://localhost:6081/vnc.html`.

---

## Licences

- Salome: LGPL v2.1 — [salome-platform.org](https://www.salome-platform.org/)
- These scripts (Dockerfile + launchers): MIT — do whatever you like with them
