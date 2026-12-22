# LucidOS

A lightweight server distribution built on Alpine Linux for older laptops and PCs.
Reference hardware: **HP ProBook 4540s**.

| | |
|---|---|
| Base | Alpine Linux 3.25 (musl, OpenRC, linux-lts) |
| Idle RAM | ~60-90 MB |
| Interface | CLI + `lucid` (dialog TUI) |
| Focus | Headless server, NAS (Samba/NFS), self-hosting, media (Jellyfin) |

## What's included

- **Laptop-as-server:** Closing the lid turns off the backlight and keeps the system running.
- **Battery as UPS:** Warns on AC loss and shuts down cleanly below the configured threshold (default 15%) or after a timeout. Supports custom hooks.
- **zram swap:** Compressed swap (zstd) sized at 50% of RAM by default.
- **Power & thermal management:** TLP tuned for AC uptime and battery runtime, plus thermal shutdown if CPU temperature stays critical.
- **Storage tuning:** I/O scheduler and readahead defaults, APM 254 to prevent aggressive laptop HDD head parking, `smartd` monitoring, and weekly `fstrim` for SSDs.
- **Security defaults:** `nftables` firewall (SSH only by default), hardened `sshd` config, and basic `sysctl` network settings.
- **App modules:** `lucid apps install samba|nfs|jellyfin|caddy|syncthing` installs packages, enables services, and opens required firewall ports.

## Layout

```
build.sh                     Entry point (Linux/WSL -> Alpine chroot -> ISO + APKs)
config/lucidos.conf          Version, Alpine branch, hardware profile
scripts/build-in-alpine.sh   APK build + mkimage invocation
profile/
  mkimg.lucidos.sh           mkimage profile
  genapkovl-lucidos.sh       Live overlay generator (runlevels, world, os-release)
overlay/etc/                 Live motd, issue, network defaults
packages/lucidos/            APKBUILD for lucidos, lucidos-hw-4540s, lucidos-hw-generic
  rootfs/
    usr/bin/lucid            Management CLI & TUI
    usr/lib/lucidos/common.sh
    usr/libexec/lucidos/     guard, zram, power-tune, firewall
    usr/share/lucidos/apps/  App module definitions (*.app)
    etc/init.d/lucid-*       OpenRC services
    etc/lucidos/lucid.conf   Main configuration
docs/HARDWARE.md             HP ProBook 4540s hardware notes
```

## Building from source

On Linux or WSL2 (Ubuntu/Debian):

```bash
sudo apt update && sudo apt install -y curl
sudo ./build.sh
```

Outputs are placed in `out/`:
- `lucidos-<version>-x86_64.iso` and `.sha256`
- `packages/` containing the built `.apk` files and `APKINDEX.tar.gz`

| Command | Action |
|---|---|
| `sudo ./build.sh` | Build ISO and `.apk` packages |
| `sudo ./build.sh shell` | Open a shell inside the build chroot |
| `sudo ./build.sh clean` | Remove the build chroot |

On Alpine Linux, `sudo ./build.sh` runs directly without creating a chroot.

## Installing on HP ProBook 4540s

1. Write the ISO to a USB drive using Rufus (DD mode), Ventoy, or `dd`.
2. In BIOS (`F10`), enable USB boot (Legacy or UEFI both work). Enable *Wake on LAN* and *Power on when AC detected* if your BIOS exposes them.
3. Boot from USB (`F9`) and log in as `root` (no password in live mode).
4. Run the installer:

   ```sh
   setup-alpine
   ```

   Choose `sys` mode at the disk step. Create a regular user and add an SSH key — root password login over SSH is disabled by default.
5. Reboot and run `lucid`.

## Usage

```sh
lucid                                 # open menu
lucid status                          # system overview
lucid apps list                       # available app modules
lucid apps install samba              # install Samba + open ports
lucid share add archive /srv/archive  # create SMB share
lucid share user alice                # add SMB user
lucid export add /srv/nfs 192.168.1.0/24 rw
lucid apps install jellyfin           # media server on :8096
lucid fw allow tcp 8080 192.168.1.0/24
lucid power                           # battery, temperature, lid status
lucid power set battery-shutdown 20
lucid power set battery-minutes 15    # shut down after 15 min on battery
lucid disks                           # block devices and SMART health
lucid ssh password off                # key-only SSH
lucid update                          # apk update && apk upgrade
```

### Power event hooks

Place executable scripts in `/etc/lucidos/hooks/<event>.d/`. Events are `ac-lost`, `ac-restored`, `battery-low`, and `shutdown`. The first argument is the battery percentage (or shutdown reason).

## License

MIT
