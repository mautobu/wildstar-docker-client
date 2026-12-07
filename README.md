# WildStar Linux Client

Docker image and runtime configuration for running the WildStar Linux client through Bezgelor and GE-Proton in a LinuxServer.io Selkies desktop container.

## Runtime design

This container intentionally does not use `privileged: true`, `SYS_ADMIN`, or `seccomp=unconfined`. It also bypasses UMU/SteamRT Pressure Vessel at game-launch time.

The desktop startup script:

1. Downloads Bezgelor if needed.
2. Runs the Bezgelor installer as the `abc` user.
3. Starts the newest GE-Proton installation directly.
4. Uses `/config/wildstar-data/bezgelor/prefix` for the Wine prefix.

The direct launcher is:

```text
/usr/local/bin/bezgelor-proton-play
```

Its source is [root/usr/local/bin/bezgelor-proton-play](root/usr/local/bin/bezgelor-proton-play).

## Build and run

From the directory containing `docker-compose.yml`:

```bash
docker compose build wildstar-client
docker compose up -d --force-recreate wildstar-client
```

The container provides its desktop through Selkies on HTTPS port `3001`. Publish that port or route it through a reverse proxy according to the compose configuration and host network.

## Web UI access

Use the host address and published port or hostname configured for this container:

```text
https://<host-address>:<published-port>
https://<configured-hostname>
```

Confirm the active binding with:

```bash
docker compose ps wildstar-client
docker ps --filter name=wildstar-client --format '{{.Ports}}'
```

## Volumes

- `/config` stores desktop settings, Bezgelor state, Proton, and the Wine prefix.
- `/client` contains the installed WildStar client directory.
- `/fonts` (optional, read-only use) holds the fonts the game's UI needs; see [Fonts](#fonts).

Map `/config` to persistent storage and `/client` to the host or volume containing the client. Adjust the corresponding compose volume entries for the deployment environment.

The client volume must contain:

```text
/client/Client64/WildStar64.exe
```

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
| `Trebuchet MS` | A UI text style (the demo-time countdown) | `trebuc.ttf`, `trebucbd.ttf`, `trebucit.ttf`, `trebucbi.ttf` | Falls back to `Noto Sans` |
| `Microsoft YaHei` | Chinese text fallback | `msyh.ttc`/`msyh.ttf`, `msyhbd.ttc`/`msyhbd.ttf` | Proton's own `msyh` stand-in is used |
| `Courier` | The in-game console | Any TrueType `Courier New` (`cour.ttf`, `courbd.ttf`, `couri.ttf`, `courbi.ttf`). `Courier` itself is a bitmap font family, so it is substituted to `Courier New` | Substituted to Proton's `Courier New` |

Substitutions for `Arial Unicode MS`, `Trebuchet MS` and `Courier` are only added when that family is **not** in
`/fonts`, so a real font is never shadowed.

What is verified: the game does ask for the four families above, and with a full Windows Fonts folder (about 190
TrueType files) in `/fonts` the text renders correctly. What is not verified: which files are the strict minimum.
The table lists what the executable requests; I did not test a reduced set. Fonts the game loads from its archive need
nothing from you, and I could not read the archive's own font list (`ApolloFonts.xml`), so a family only referenced
there would not appear above.

Compose: `fonts:/fonts` in the service's `volumes` (and a `fonts` entry under top-level `volumes`) as in
`docker-compose.yml`. After changing the contents of `/fonts`, restart the container; the next start re-installs them.
To force a re-install, run `docker exec -u abc wildstar-client env FORCE=1 /usr/local/bin/wildstar-apply-fonts`
with the game stopped.

## Automatic startup

`/defaults/startwm.sh` starts the direct GE-Proton launcher in the background after the desktop session begins. `/defaults/autostart` also delegates to the direct launcher.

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

The launcher selects the newest `GE-Proton*` directory under:

```text
/config/wildstar-data/Steam/compatibilitytools.d
```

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

### GE-Proton is not found

Run the Bezgelor installer again:

```bash
docker exec wildstar-client su - abc -c '/config/wildstar/bezgelor-linux.sh install --client-dir /client --yes'
```

### BEZGELOR starter is missing

Confirm that `/config/wildstar-data/bezgelor/wildstar-start.exe` exists:

```bash
docker exec wildstar-client ls -l /config/wildstar-data/bezgelor/wildstar-start.exe
```

Re-run the installer if the file is missing.

### Prefix appears partially initialized

The direct launcher uses `/config/wildstar-data/bezgelor/prefix`. The generated `prefix123` alias is recreated by the launcher and should point to `prefix`.

Inspect the alias and prefix:

```bash
docker exec wildstar-client ls -ld /config/wildstar-data/bezgelor/prefix /config/wildstar-data/bezgelor/prefix123
```

### UMU or SteamRT is still running

The desktop should call `/usr/local/bin/bezgelor-proton-play`, not `bezgelor-launcher play`. Rebuild and recreate the container after confirming [root/defaults/startwm.sh](root/defaults/startwm.sh) contains the direct launcher command.

### Project status

The scripts and documentation may contain AI-generated text or code. Operational changes should be reviewed and tested in the target environment.