# WildStar Linux Client

Docker image and runtime configuration for running the WildStar Linux client through Bezgelor and GE-Proton in a LinuxServer.io Selkies desktop container. You play in a web browser; the game runs in the container on the host's NVIDIA GPU.

## Requirements

- A Linux Docker host with Docker Compose, an **NVIDIA GPU**, the NVIDIA driver, and the
  [NVIDIA Container Toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/) (the compose file uses
  `runtime: nvidia`). Built and tested with a Tesla P100 on driver 570.133.07.
- Your own copy of the **WildStar client files** (not included). About 14 GB.
- Internet access when building the image (to download GE-Proton) and from the container at every start
  (to fetch the Bezgelor installer and field kit).
- Optional: licensed Windows fonts for correct UI text (see [Fonts](#fonts)).

## Setup

### 1. Match the image to the host's NVIDIA driver

The image bundles the 32-bit NVIDIA graphics libraries, and they must be the **same version as the host driver**.
Find the host version:

```bash
nvidia-smi --query-gpu=driver_version --format=csv,noheader
```

The Dockerfile defaults to `570.133.07`. If yours differs, set the version and its checksum (the `.run` file from
NVIDIA's download server) as build args in `docker-compose.yml`:

```yaml
    build:
      context: .
      args:
        NVIDIA_DRIVER_VERSION: "<your version>"
        NVIDIA_DRIVER_SHA256: "<sha256 of NVIDIA-Linux-x86_64-<your version>.run>"
```

```bash
curl -fsSL https://us.download.nvidia.com/XFree86/Linux-x86_64/<version>/NVIDIA-Linux-x86_64-<version>.run | sha256sum
```

A mismatch shows up as `Driver/library version mismatch` or a game that cannot find a GPU. Do not install the driver
from Ubuntu's packages: Ubuntu 26.04 has no 570 packages and `libnvidia-gl-570` actually installs 580.

### 2. Provide the WildStar client

Put the client in `./client` next to `docker-compose.yml` (mounted at `/client`). It must contain:

```text
client/Client64/WildStar64.exe
client/Patch/            (the game data archives)
```

### 3. (Recommended) Provide fonts

Copy your licensed fonts into the `fonts` volume (mounted at `/fonts`). For example, from a Windows `Fonts` folder:

```bash
docker volume create fonts
docker run --rm -v fonts:/fonts -v /path/to/Fonts:/src:ro alpine cp -r /src/. /fonts/
```

You can instead bind-mount a host folder by replacing `fonts:/fonts` with `./fonts:/fonts` in the compose file. Without
fonts the game still works and uses open-source substitutes; see [Fonts](#fonts).

### 4. Build and start

From the directory containing `docker-compose.yml`:

```bash
docker compose build wildstar-client
docker compose up -d --force-recreate wildstar-client
```

### 5. First start

The image build downloads and verifies GE-Proton (about 600 MB). On first start, the startup script downloads the
Bezgelor installer and field kit, and Proton initializes the Wine prefix when the game launches. Follow progress with:

```bash
docker logs -f wildstar-client
docker exec wildstar-client tail -f /tmp/bezgelor-proton.log
```

The upstream installer may warn that GE-Proton has not been downloaded: it does not check the image's bundled copy.

The fonts are installed on the **next game launch** (the prefix has to exist first), so once the game has reached the
login screen for the first time, close it and let it relaunch, or restart the container:

```bash
docker compose restart wildstar-client
```

Check the setup: the GPU is visible and the 32-bit libraries match the host.

```bash
docker exec wildstar-client nvidia-smi --query-gpu=name,driver_version --format=csv,noheader
```

## Connecting

### Open the game in a browser

The container serves its desktop through Selkies on port `3001` (published as `3001:3001` in the compose file). Open:

```text
https://<host-address>:3001
```

or the hostname of your reverse proxy. Behind a reverse proxy, WebSocket upgrades must be passed through (Selkies
streams over WebSockets). Confirm the binding with `docker compose ps wildstar-client`.

**There is no authentication on this port** (the Selkies log reports `access open`): anyone who can reach it controls
the game session. Keep it on a trusted network, or put it behind a VPN or an authenticating reverse proxy. Do not
publish it directly to the internet.

Click inside the browser tab to capture the mouse. The game runs fixed at 1920x1080 (`SELKIES_MANUAL_*` in the compose
file) and the stream includes audio. Gamepads are enabled (`SELKIES_GAMEPAD_ENABLED`).

### Log in to the game

The login screen connects to the Bezgelor server `bezgelor.com`. Create a free account at
<https://bezgelor.com/register>, then enter that email address and password on the game's login screen. "Remember Email
Address" saves only the email. The server address is stored in `/config/wildstar-config/bezgelor/linux.conf`
(`SERVER=`), written by the Bezgelor installer.

### Check that rendering is correct

The version line in the top-right corner of the login screen should end in **`DX9`**, and the login scene should show
a textured nebula, a green ringed planet and an orange planet. The container deliberately forces the game's DX9
renderer: on this stack the DX11 renderer draws all textured 3D geometry black. The switch is
`d3d11.maxFeatureLevel = 10_0` in [root/usr/local/share/wildstar/dxvk.conf](root/usr/local/share/wildstar/dxvk.conf),
loaded by the launcher. See [Troubleshooting](#scene-is-black-or-textures-are-missing).

## Runtime design

This container intentionally does not use `privileged: true`, `SYS_ADMIN`, or `seccomp=unconfined`. It also bypasses UMU/SteamRT Pressure Vessel at game-launch time.

The desktop startup script:

1. Downloads the Bezgelor installer and field kit.
2. Runs the Bezgelor installer as the `abc` user.
3. Starts the newest GE-Proton installation in `/config` directly, or the image's bundled copy if none exists.
4. Uses `/config/wildstar-data/bezgelor/prefix` for the Wine prefix.

The direct launcher is:

```text
/usr/local/bin/bezgelor-proton-play
```

Its source is [root/usr/local/bin/bezgelor-proton-play](root/usr/local/bin/bezgelor-proton-play).

## Volumes

- `/config` stores desktop settings, Bezgelor state, the Wine prefix, and any separately installed Proton versions.
  Keep it on persistent storage.
- `/client` contains the installed WildStar client directory.
- `/fonts` (optional, only read) holds fonts for the game's UI; see [Fonts](#fonts).

The startup path always launches the game with the client at `/client`. The `CLIENT_LOCATION` variable in the compose
file is not used by it, so mount the client at `/client`.

## Fonts

Most UI text uses fonts the game loads from its own data archive, but some text (text inputs, UI sprite documents, the
console, the watermark) is drawn through Windows by font name. A Wine prefix lacks those fonts, so Wine falls back to a
serif face (Times-like). Microsoft's fonts cannot be shipped in this image, so supply licensed copies in the `/fonts`
volume.

At every start, `bezgelor-proton-play` runs `wildstar-apply-fonts`, which copies the `*.ttf`, `*.ttc` and `*.otf`
files from `/fonts` into the prefix's `drive_c/windows/Fonts` and registers them in the Wine registry. It does nothing
when nothing has changed. Registration is generated from the fonts' own names, so any file name works.

**If `/fonts` is missing or empty**, the game still starts and open-source substitutes are registered instead:
`Arial Unicode MS` and `Courier` use Proton's Arial and Courier New stand-ins (Liberation-based), and `Trebuchet MS`
uses the image's Noto Sans. These are close in metrics and style but not identical to the originals. A substitute is
only added for a family that is not installed, so fonts supplied later (or installed earlier) are never shadowed.

These family names are requested by `WildStar64.exe` (found by scanning the executable for font names):

| Family requested | Used for | Provide (files in `/fonts`) | If missing |
| --- | --- | --- | --- |
| `Arial Unicode MS` | The default UI text family: text inputs (e.g. the login email box), UI sprite docs, input map, watermark | `ARIALUNI.TTF` (any file name, e.g. `Arial-Unicode-MS.ttf`) | Falls back to `Arial` (Proton's stand-in). Still not the original look |
| `Trebuchet MS` | A UI text style (referenced beside the `demotime.remaining` string) | `trebuc.ttf`, `trebucbd.ttf`, `trebucit.ttf`, `trebucbi.ttf` | Falls back to `Noto Sans` |
| `Microsoft YaHei` | Likely CJK/Chinese UI text (usage inferred from where the name appears) | `msyh.ttc`, `msyhbd.ttc` | Proton's own `msyh` stand-in is used |
| `Courier` | The in-game console | Any TrueType `Courier New` (`cour.ttf`, `courbd.ttf`, `couri.ttf`, `courbi.ttf`). `Courier` itself is a bitmap font family, so it is substituted to `Courier New` | Substituted to Proton's `Courier New` |

Substitutions for `Arial Unicode MS`, `Trebuchet MS` and `Courier` are only added when that family is **not** in
`/fonts`, so a real font is never shadowed.

What is verified: the game does ask for the four families above, and with a full Windows Fonts folder (about 190
TrueType files) in `/fonts` the UI text looked much better. What is not verified: which files are the strict minimum.
The table lists what the executable requests; a reduced set has not been tested. Fonts the game loads from its archive
need nothing from you, and the archive's own font list (`ApolloFonts.xml`) could not be read, so a family only
referenced there would not appear above.

Compose: `fonts:/fonts` in the service's `volumes` (and a `fonts` entry under top-level `volumes`) as in
`docker-compose.yml`. After changing the contents of `/fonts`, restart the container; the next start re-installs them.
To force a re-install, run `docker exec -u abc wildstar-client env FORCE=1 /usr/local/bin/wildstar-apply-fonts`
with the game stopped.

## Automatic startup

`/defaults/startwm.sh` supervises the direct launcher in both desktop modes. When the game closes, it restarts
automatically. Rapid exits retry with an increasing delay (2 to 60 seconds); a run lasting at least a minute resets the
delay. Stopping the desktop stops the supervisor without interrupting an active game; stopping the container ends all
its processes. Launcher and supervisor locks prevent duplicate launches, including from an older Openbox autostart
file retained in `/config`. Retry messages and errors appear in
`/tmp/bezgelor-proton.log`.

After building the image, run `bash tests/supervision.sh` to test the restart and locking behavior in an isolated
container.

No UMU runtime environment variables are required:

```text
UMU_NO_RUNTIME=1
PRESSURE_VESSEL_VERBOSE=1
```

The container should remain restricted. Do not add `SYS_ADMIN`, `seccomp=unconfined`, or privileged mode to the compose service as a workaround.

## Direct launch

Open a terminal in the container and run:

```bash
sudo -u abc /usr/local/bin/bezgelor-proton-play
```

The direct launcher exits if another game launch is already running.

The launcher selects the newest `GE-Proton*` directory under:

```text
/config/wildstar-data/Steam/compatibilitytools.d
```

If none exists, it uses the image's bundled `/opt/wildstar/GE-Proton`. Set `PROTON_DIR` to use a specific installation
instead. To change the bundled release at build time, set both `GE_PROTON_VERSION` and `GE_PROTON_SHA256` to the release
tag and SHA-256 of its `-x86_64.tar.gz` asset.

It requires:

```text
/config/wildstar-data/bezgelor/wildstar-start.exe
/config/wildstar-data/bezgelor/prefix
/client/Client64/WildStar64.exe
```

## Logs

Desktop startup logs:

```bash
docker logs --tail 200 wildstar-client
docker exec wildstar-client tail -n 200 /tmp/bezgelor-proton.log
```

Check for active launch processes:

```bash
docker exec wildstar-client ps aux | grep -E 'bezgelor-proton-play|GE-Proton|pressure-vessel|umu|WildStar'
```

A valid direct launch should show `proton waitforexitandrun` and should not show UMU or `pressure-vessel-wrap`.

## Troubleshooting

### Scene is black or textures are missing

Confirm the top-right version line of the login screen ends in `DX9`. If it says `DX11`, the DXVK setting is not being
applied. Check that the config exists in the container and that the launcher exports it:

```bash
docker exec wildstar-client cat /usr/local/share/wildstar/dxvk.conf
docker exec wildstar-client grep DXVK_CONFIG_FILE /usr/local/bin/bezgelor-proton-play
```

Rebuild and recreate the container if either is missing.

### `Driver/library version mismatch` or no GPU in the game

The image's NVIDIA libraries do not match the host driver. See [Setup, step 1](#1-match-the-image-to-the-hosts-nvidia-driver).

### UI text is in a serif (Times-like) font

See [Fonts](#fonts). Make sure the container was restarted once after the first successful start, and check
`docker exec wildstar-client grep fonts: /tmp/bezgelor-proton.log` for lines starting with `fonts:`.

### GE-Proton is not found

Check `/tmp/bezgelor-proton.log` for the path that failed. Rebuild and recreate the container if the bundled copy is
missing. If a `PROTON_DIR` override or a GE-Proton directory in `/config` is invalid, fix it or remove the override or
invalid installation.

### BEZGELOR starter is missing

Confirm that `/config/wildstar-data/bezgelor/wildstar-start.exe` exists:

```bash
docker exec wildstar-client ls -l /config/wildstar-data/bezgelor/wildstar-start.exe
```

Re-run the installer if the file is missing.

### Prefix appears partially initialized

The direct launcher uses `/config/wildstar-data/bezgelor/prefix`. The generated `prefix123` alias points to `prefix`,
and `prefix/pfx` points to `.` so Proton and the Bezgelor installer use the same Wine prefix.

Inspect the alias and prefix:

```bash
docker exec wildstar-client ls -ld /config/wildstar-data/bezgelor/prefix /config/wildstar-data/bezgelor/prefix123 /config/wildstar-data/bezgelor/prefix/pfx
```

### UMU or SteamRT is still running

The desktop should call `/usr/local/bin/bezgelor-proton-play`, not `bezgelor-launcher play`. Rebuild and recreate the container after confirming [root/defaults/startwm.sh](root/defaults/startwm.sh) contains the direct launcher command.

### Project status

The scripts and documentation may contain AI-generated text or code. Operational changes should be reviewed and tested in the target environment.