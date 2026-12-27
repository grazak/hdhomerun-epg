# HDHomeRun EPG → XMLTV (your own local copy)

This is your own local copy of the `thekoma/HDHomeRunEPG-to-XmlTv` project.
It fetches the program guide from your HDHomeRun device and serves it as an
XMLTV file your media server (Jellyfin/Plex/Emby) can read, plus it has a
small web dashboard and a TV guide view.

**What was fixed compared to the original:**
- Every setting is now printed in the container log on startup, so you can
  immediately see what value the app is actually using and whether it came
  from your environment or a built-in default — no more guessing or editing
  Python files by hand.
- Dependency versions are pinned, so a future rebuild won't silently pull in
  a different version and change behaviour underneath you.
- The Dockerfile's base image was bumped from `python:3.9-slim` (past
  end-of-life, and too old for the pinned package versions) to
  `python:3.12-slim` (current, supported).
- The cache is mounted as a folder rather than a single file, which is more
  forgiving on Unraid.
- A `deploy.sh` script captures the *entire* working setup — image build,
  port, path mount, and all eight environment variables — as one file, so
  the whole container can be recreated from scratch with a single command.
- The image is now tagged with a version number (e.g. `1.0.0`), so you can
  tell at a glance which build is running instead of seeing "not available"
  in Unraid's version column (which only applies to images pulled from a
  registry — a self-built local image has nothing to compare against, so
  that field can never show real update info for it; a version tag is the
  practical alternative).

---

## Recommended: deploy with `deploy.sh`

This is the confirmed-working configuration from your setup, captured in one
script. Re-running it rebuilds the image and recreates the container with
every setting already correct — no manual UI steps needed.

### Step 1 — Copy the files onto your Unraid box

Create a folder, for example:
```
/mnt/user/appdata/hdhomerun-epg/
```

Copy everything from this zip into it. You should end up with:
```
/mnt/user/appdata/hdhomerun-epg/Dockerfile
/mnt/user/appdata/hdhomerun-epg/deploy.sh
/mnt/user/appdata/hdhomerun-epg/requirements.txt
/mnt/user/appdata/hdhomerun-epg/app/...
/mnt/user/appdata/hdhomerun-epg/hdhomerun_epg/...
```

### Step 2 — Run it

Open Unraid's **Terminal** and run:

```bash
cd /mnt/user/appdata/hdhomerun-epg
chmod +x deploy.sh
./deploy.sh
```

This will:
1. Build the image (`hdhomerun-epg-local`) from the Dockerfile.
2. Remove any existing container named `hdhomerunepgxml`, if present.
3. Start a fresh container with the confirmed port (`8080:8000`), path
   mount (`/mnt/user/epgdata/` → `/data`), and all eight `HDHOMERUN_*`
   environment variables already set correctly.
4. Tail the container's log so you can immediately see the
   `⚙️ Loaded configuration` block and confirm every variable shows
   `(ENV/override)`. Press `Ctrl+C` to stop watching — the container keeps
   running.

If you ever rebuild your Unraid server, move to a different machine, or just
want to recreate everything from a clean slate, this one script is all you
need — you don't have to remember or re-enter anything in the Docker UI.

### Changing a setting later

Open `deploy.sh` in a text editor, change the value you want under
"App settings", save, and re-run `./deploy.sh`. It safely replaces the
existing container — your cached EPG data in `/mnt/user/epgdata/` is
untouched since it lives outside the container.

### Tracking versions

`deploy.sh` has a `VERSION="1.0.0"` line near the top. Bump this number
each time you make a real change (to the code, or to a setting you want to
remember), then re-run `./deploy.sh`. The image gets tagged with that
version (e.g. `hdhomerun-epg-local:1.0.1`), so you can always tell which
build is currently running:

```bash
docker inspect hdhomerunepgxml --format '{{.Config.Image}}'
```

This will print something like `hdhomerun-epg-local:1.0.0`. Unraid's own
**Version** column on the Docker tab will still say "not available" for
this container — that column only works for images pulled from a registry
(Docker Hub, ghcr.io, etc.) where Unraid can check for a newer published
version. A self-built local image has no registry to check against, so
that field can never show real info for it; the `docker inspect` command
above (or just reading the tag in `deploy.sh`) is the practical substitute.

### Setting reference

| Variable | Meaning |
|---|---|
| `HDHOMERUN_HOST` | Your HDHomeRun device's IP |
| `HDHOMERUN_EPG_DAYS` | Days of EPG data to fetch |
| `HDHOMERUN_EPG_HOURS` | Size of each fetch chunk, in hours |
| `HDHOMERUN_DEBUG_MODE` | `on` or `off` |
| `HDHOMERUN_CACHE_ENABLED` | `true` or `false` |
| `HDHOMERUN_CACHE_DB_PATH` | Path to the SQLite cache file (point inside `/data` so it persists) |
| `HDHOMERUN_CACHE_TTL_SECONDS` | Seconds before cached data is refreshed |
| `HDHOMERUN_OUTPUT_FILENAME` | Currently unused by the web app (see comment in `hdhomerun_epg/config.py`) — kept for completeness |

### Use it

- Dashboard: `http://<your-unraid-ip>:8080/`
- TV Guide: `http://<your-unraid-ip>:8080/guide`
- XMLTV feed (point your media server here): `http://<your-unraid-ip>:8080/epg.xml`

(Change `8080` if you edited `HOST_PORT` in `deploy.sh`.)

---

## Alternative: managing it through Unraid's Docker UI instead

If you'd rather keep using Unraid's **Docker tab → Edit** screen instead of
`deploy.sh` (for example, to use Unraid's GUI for starting/stopping/
auto-update notifications), you can still do that — `deploy.sh` and the
Docker UI both just produce a normal Docker container, so either approach
works on the same container.

To build the image manually instead of via the script:
```bash
cd /mnt/user/appdata/hdhomerun-epg
docker build -t hdhomerun-epg-local .
```
Then in the Docker tab, **Edit** your container, change **Repository** to
`hdhomerun-epg-local`, and make sure each setting in the table above is
added as a **Variable** row (not a **Path** row — this distinction is easy
to get wrong, and Unraid won't let you change a row's type after creation,
so if one's wrong, remove it and add a fresh row).

### Checking it worked

Either way you deploy, check the container log. Near the top you should see:

```
⚙️  Loaded configuration (env_prefix='HDHOMERUN_'):
   HDHOMERUN_HOST = '192.168.1.63'  (ENV/override)
   HDHOMERUN_EPG_DAYS = 7  (ENV/override)
   ...
```

Every setting you've configured should show `(ENV/override)`. Anything
showing `(default)` means that variable isn't reaching the container.

---

## Why your original `.env` file approach didn't work

You were editing a `.env` file next to a `docker-compose.yml` and expecting
it to set things like `HDHOMERUN_HOST` inside the container. That `.env`
file is read by **Docker Compose itself**, on the host — it's only used to
fill in placeholders inside `docker-compose.yml`. It's never copied into the
container, so the app never saw it. Both `deploy.sh` and the Unraid
Docker UI's Variable rows set real environment variables directly, which is
the only path that reliably reaches the app.

## If something goes wrong

Check the log first. If a Variable still shows `(default)` when it
shouldn't:
- Using `deploy.sh`: double check the spelling of the variable name in the
  script matches exactly (e.g. `HDHOMERUN_CACHE_DB_PATH`).
- Using the Unraid Docker UI: the row is most likely the wrong **Config
  Type** (Path instead of Variable), or was never fully saved before
  clicking Apply. Remove it and add a fresh row.
