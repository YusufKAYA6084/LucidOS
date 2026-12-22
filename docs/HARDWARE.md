# HP ProBook 4540s donanım notları

LucidOS'un referans donanımı. Ayarlar bu makineye göre yapıldı, ancak aynı dönemdeki (2011–2013) çoğu laptop ve masaüstü için de geçerlidir.

## Donanım ve sürücüler

| Bileşen | Model (yaygın varyantlar) | Linux sürücüsü | Firmware paketi |
|---|---|---|---|
| CPU | Intel Core i3/i5/i7 3. nesil (Ivy Bridge), bazı modellerde Pentium/Celeron | `intel_pstate`, `coretemp` | `intel-ucode` |
| iGPU | Intel HD Graphics 4000 / 2500 | `i915` | (gerekmez) |
| dGPU (bazı modeller) | AMD Radeon HD 7650M (switchable) | `radeon` (`runpm=1`) | `linux-firmware-radeon` |
| Ethernet | Realtek RTL8111/8168 (Gigabit) | `r8169` | `linux-firmware-rtl_nic` |
| Wi-Fi | Intel Centrino 6205/2230 · Atheros AR9485 · Broadcom BCM43xx · Ralink | `iwlwifi` / `ath9k` / `brcmsmac` / `rt2800pci` | `linux-firmware-intel`, `-other`, `-brcm` |
| Disk | 2.5" SATA (HDD veya SSD), bazılarında optik sürücü | `ahci` | — |
| RAM | DDR3, 2 slot, en fazla 16 GB | — | — |
| Fan | EC/BIOS kontrollü | (yazılımla kontrol edilemez) | — |

Bu paketlerin tamamı `lucidos-hw-4540s` meta paketiyle gelir. Canlı ISO'nun modloop'u ise tüm `linux-firmware`'i içerir, bu yüzden canlı sistem başka donanımda da açılır. Farklı bir makineye kurduysanız:

```sh
apk add lucidos-hw-generic     # tüm firmware + Intel/AMD mikrokod
```

## Sunucu kullanımı için öneriler

- **Bataryayı takılı bırakın.** Eskimiş olsa bile kısa kesintilerde UPS görevi görür. Sağlığını `lucid power` ile kontrol edin. Göstergesi güvenilmez bataryalarda `lucid power set battery-minutes 10` kullanın.
- **Şişmiş batarya kullanmayın.** Şişkinlik veya ısınma varsa çıkarın. 7/24 prizde duran eski Li-ion piller risklidir.
- **Toz ve fan:** 10 yıllık bir laptopta termal macun ve fan temizliği sıcaklığı 15–25°C düşürebilir. LucidOS 97°C'yi üç kez üst üste görürse sistemi güvenli şekilde kapatır.
- **Kapak açık ve havalandırma:** Kapak kapalıyken klavye üstünden ısı atılamaz. Alttaki hava girişinin açık kalması için laptopu yükseltin.
- **HDD yerine SSD:** Ucuz bir SATA SSD en büyük performans artışını sağlar. Optik sürücü yerine HDD caddy takarak ikinci bir veri diski ekleyebilirsiniz (NAS için ideal).
- **RAM:** 8 GB DDR3 (2×4 GB) ucuzdur ve Jellyfin ile Samba'nın birlikte rahat çalışması için yeterlidir.
- **Kablolu ağ:** Sunucu için Wi-Fi yerine Ethernet kullanın. Wake-on-LAN yalnızca kabloluda çalışır.
- **Jellyfin:** HD 4000 donanım kodlamada yalnızca H.264 destekler. HEVC/4K dönüştürme bu CPU için ağırdır, doğrudan oynatmayı tercih edin.

## Bilinen kısıtlar

- Batarya şarj eşiği (ör. %80'de durdurma) bu modelde Linux'tan ayarlanamaz.
- Fan eğrisi BIOS'tadır, değiştirilemez. BIOS'u güncel tutmak fan davranışını iyileştirebilir.
- Bluetooth ve WWAN, TLP tarafından açılışta kapatılır (`/etc/tlp.d/90-lucidos.conf`).
