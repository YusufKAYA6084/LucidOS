# HP ProBook 4540s hardware notes

The ProBook 4540s is the reference machine for LucidOS. The defaults also fit most laptops and desktops from the same era (2011-2013).

## Hardware and drivers

| Component | Common variants | Driver | Firmware package |
|---|---|---|---|
| CPU | Intel Core i3/i5/i7 3rd gen (Ivy Bridge), Pentium/Celeron | `intel_pstate`, `coretemp` | `intel-ucode` |
| iGPU | Intel HD Graphics 4000 / 2500 | `i915` | — |
| dGPU (some SKUs) | AMD Radeon HD 7650M (switchable) | `radeon` (`runpm=1`) | `linux-firmware-radeon` |
| Ethernet | Realtek RTL8111/8168 (Gigabit) | `r8169` | `linux-firmware-rtl_nic` |
| Wi-Fi | Intel Centrino 6205/2230, Atheros AR9485, Broadcom BCM43xx, Ralink | `iwlwifi` / `ath9k` / `brcmsmac` / `rt2800pci` | `linux-firmware-intel`, `-other`, `-brcm` |
| Storage | 2.5" SATA HDD/SSD, optional optical bay | `ahci` | — |
| Memory | DDR3, 2 slots, up to 16 GB | — | — |
| Fan | EC/BIOS controlled | not controllable from Linux | — |

The `lucidos-hw-4540s` metapackage pulls in the subset above. If you install on a different machine, switch to the full firmware set:

```sh
apk add lucidos-hw-generic
```

## Notes for 24/7 use

- **Battery:** Even a worn battery works as a short-term UPS. Check its health with `lucid power`. If the charge gauge is unreliable, set `lucid power set battery-minutes 10`. Remove any swollen battery immediately.
- **Cooling:** On a 10+ year old laptop, cleaning dust and replacing thermal paste makes a noticeable difference. `lucid-guard` shuts down cleanly if CPU temperature hits 97°C three checks in a row.
- **Lid & airflow:** Heat vents partly through the keyboard area; prop the laptop slightly so bottom intakes stay clear.
- **Storage:** A cheap SATA SSD is the biggest responsiveness upgrade. An optical-bay HDD caddy gives you a second drive for NAS storage.
- **Memory:** 8 GB DDR3 (2x4 GB) is comfortable for running Jellyfin and Samba together.
- **Networking:** Prefer Ethernet over Wi-Fi; Wake-on-LAN only works on wired links.
- **Jellyfin:** HD 4000 VAAPI only handles H.264/MPEG-2. HEVC/AV1 transcoding falls back to software and will peg a dual-core CPU — use direct play where possible.

## Known limitations

- Battery charge thresholds (e.g. stop at 80%) are not exposed by the EC on this model.
- Fan curve lives in BIOS. Updating BIOS may improve acoustic behavior.
- Bluetooth and WWAN are disabled at boot by TLP (`/etc/tlp.d/90-lucidos.conf`).
