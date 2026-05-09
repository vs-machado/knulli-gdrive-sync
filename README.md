# knulli-gdrive-sync

Automatically sync RetroArch saves from Knulli (RG35XX-PLUS, RG40XX, etc.) to Google Drive.

Runs **after every game exit** via EmulationStation's game-end hook. No boot scripts, no background watchers, no performance impact.

## How it works

Play a game ? exit ? game-end hook fires ? sync-saves.sh runs ? backups saves ? syncs to Drive

| Safeguard | What it does |
|-----------|-------------|
| Auto-backup | Saves a timestamped copy before every sync (sync/backups/YYYY-MM-DD_HHMMSS/) |
| --checksum | Compares file content via MD5, not timestamps ? prevents a newer corrupted file from overwriting a good backup |
| Bidirectional | Uploads local changes, downloads remote changes ? both sides stay in sync |
| Lock file | Prevents concurrent syncs |

### Why --checksum matters

Without it, rclone compares only timestamps. A corrupted save with a newer timestamp would overwrite your good backup on Drive.

With --checksum, rclone compares MD5 hashes:
- Same hash ? skip (even if timestamps differ)
- Different hash ? transfers the differing file, then the reverse sync restores the good copy from Drive

If both copies somehow get corrupted, the timestamped backup in sync/backups/ is your safety net.

## Files

```
knulli-gdrive-sync/
??? README.md
??? sync/
?   ??? sync-saves.sh        # Main sync script
?   ??? rclone.conf          # Template (generate your own, see setup)
??? system/
    ??? scripts/game-end/
        ??? sync-saves.sh    # ES hook
```

### On your SD card

```
G:\sync\sync-saves.sh                                    -> /userdata/sync/sync-saves.sh
G:\sync\rclone.conf                                      -> /userdata/sync/rclone.conf
G:\system\configs\emulationstation\scripts\game-end\sync-saves.sh -> /userdata/system/.../game-end/sync-saves.sh
```

## Setup

### 1. Create a Google Drive client ID (recommended)

Using rclone's default client ID works, but creating your own avoids rate limits.

Follow [rclone's official guide](https://rclone.org/drive#making-your-own-client-id) to create your own OAuth client ID. Save the Client ID and Client Secret.

### 2. Generate the rclone config

#### Option A: rclone config (easiest, works on most systems)

1. Download rclone from [rclone.org/downloads](https://rclone.org/downloads/) and unzip it
2. Open a **terminal in the rclone folder** (or add it to PATH)
3. Run:

```bash
rclone config
```

Select **n** (new remote), name it `gdrive`, type `drive`. For scope choose **option 3** (`drive.file` — only reads/writes files rclone creates). Leave client ID and secret blank (uses rclone's defaults). When asked **"Use web browser to automatically authenticate?"** select **Y** — it opens your browser, log into Google, done.

Running `rclone config` **auto-creates `rclone.conf`**. Find it at:

| OS | Default location |
|----|-----------------|
| Linux/macOS | `~/.config/rclone/rclone.conf` |
| Windows | `%APPDATA%\rclone\rclone.conf` |

#### Option B: rclone authorize (when port 53682 is blocked)

If you have **WSL, Hyper-V, or Docker** installed, Windows may reserve port 53682. Run from **WSL** instead:

```bash
# Install rclone in WSL
sudo apt install rclone   # or download from rclone.org

# Authorize with your own client ID (optional but recommended)
rclone authorize "drive" "$(echo -n '{"client_id":"YOUR_CLIENT_ID","client_secret":"YOUR_CLIENT_SECRET"}' | base64 -w0)"
```

This also creates/updates `rclone.conf` at `~/.config/rclone/rclone.conf` inside WSL.

### 3. Copy rclone.conf to your SD card

Copy `rclone.conf` to `SDCARD_PARTITION:\sync\rclone.conf`:

```
cp ~/.config/rclone/rclone.conf /path/to/sd/sync/rclone.conf
```

It should look like:

```ini
[gdrive]
type = drive
client_id = YOUR_CLIENT_ID
client_secret = YOUR_CLIENT_SECRET
scope = drive.file
token = {"access_token":"...","token_type":"Bearer","refresh_token":"...","expiry":"..."}
```

### 4. Copy the files to your SD card

```
G:\sync\sync-saves.sh
G:\sync\rclone.conf
G:\system\configs\emulationstation\scripts\game-end\sync-saves.sh
```

### 5. Boot Knulli and play

- Boot the device
- Connect to WiFi
- Play any game, save, exit
- Saves sync to gdrive:retroarch-saves/saves/ and gdrive:retroarch-saves/retroarch-saves/

### 6. Verify

Check G:\sync\sync.log for:

```
[2026-01-01 12:00:00] === sync triggered ===
[2026-01-01 12:00:05] backing up saves to /userdata/sync/backups/2026-01-01_120000/saves
[2026-01-01 12:00:06] uploading saves to Drive
[2026-01-01 12:00:10] downloading saves from Drive
[2026-01-01 12:00:11] === sync done ===
```

## Reverting

Delete these files from the SD card:

- G:\sync\ (entire folder)
- G:\system\configs\emulationstation\scripts\game-end\sync-saves.sh

No original system files are touched.

## Requirements

- Knulli (any device: RG35XX-PLUS, RG40XX, etc.)
- exFAT or ext4 userdata partition
- WiFi connection on the device
- Google account

## License

MIT
