# LucidOS

**Eski donanım, yeni görev.** Eski bilgisayarları ev sunucusuna çeviren, Alpine Linux tabanlı hafif bir sunucu dağıtımı.
Referans donanım: **HP ProBook 4540s**.

| | |
|---|---|
| Taban | Alpine Linux 3.25 (musl, OpenRC, linux-lts) |
| Boşta RAM | yaklaşık 60–90 MB |
| Arayüz | Sadece CLI + `lucid` yönetim aracı (dialog menüsü) |
| Hedef | Başsız sunucu, NAS (Samba/NFS), self-hosting, medya (Jellyfin) |

## Özellikler

- **Laptop sunucu gibi çalışır:** kapak kapanınca sistem çalışmaya devam eder, yalnızca ekran ışığı söner.
- **Batarya UPS olarak kullanılır:** elektrik kesilince uyarı verir, belirlenen yüzdede (varsayılan %15) veya süre dolunca güvenli kapanır. Kanca (hook) desteği vardır.
- **zram swap:** RAM'in %50'si kadar zstd ile sıkıştırılmış swap; 4 GB RAM'li makinede etkin olarak yaklaşık 6 GB kullanılabilir.
- **Güç ve termal yönetimi:** TLP (AC/batarya profilleri, switchable Radeon GPU'yu kapatma), CPU aşırı ısınırsa güvenli kapanma.
- **HDD/SSD ayarları:** I/O zamanlayıcı, readahead, laptop HDD'lerinde kafa park etmeyi önleme (APM 254), SMART izleme (smartd), haftalık TRIM.
- **Güvenlik:** nftables güvenlik duvarı (varsayılan olarak yalnızca SSH açık), SSH sertleştirme, sysctl ağ ayarları.
- **Tek komutla uygulama kurulumu:** `lucid apps install samba|nfs|jellyfin|caddy|syncthing`. Paket, servis ve güvenlik duvarı birlikte ayarlanır.

## Proje yapısı

```
build.sh                     Giriş noktası (WSL/Linux -> Alpine chroot -> ISO)
config/lucidos.conf          Sürüm, Alpine dalı, donanım profili
scripts/build-in-alpine.sh   Paket derleme + mkimage
profile/
  mkimg.lucidos.sh           ISO profili (mkimage)
  genapkovl-lucidos.sh       Canlı sistem overlay'i (servisler, world, os-release)
overlay/etc/                 motd, issue, ağ (canlı sistem)
packages/lucidos/            APK paketi: lucidos, lucidos-hw-4540s, lucidos-hw-generic
  APKBUILD
  rootfs/
    usr/bin/lucid                    Yönetim aracı
    usr/lib/lucidos/common.sh        Ortak fonksiyonlar
    usr/libexec/lucidos/             guard, zram, power-tune, firewall
    usr/share/lucidos/apps/*.app     Uygulama modülleri
    etc/init.d/lucid-*               OpenRC servisleri
    etc/lucidos/lucid.conf           Ana yapılandırma
    etc/{sysctl.d,modprobe.d,tlp.d,ssh/sshd_config.d,periodic,profile.d}
docs/HARDWARE.md             HP ProBook 4540s donanım notları
```

## ISO derleme (Windows + WSL2)

**1. WSL2'yi kur** (bir kerelik; yönetici PowerShell'de çalıştır, sonra bilgisayarı yeniden başlat):

```powershell
wsl --install -d Ubuntu
```

**2. WSL içinde derle:**

```bash
cd /mnt/d/LucidOS
sudo apt update && sudo apt install -y curl
sudo ./build.sh            # -> out/lucidos-0.1.0-x86_64.iso
```

`build.sh` şunları yapar: Alpine minirootfs'i `/var/lib/lucidos-build` altına kurar, chroot içinde `lucidos` APK paketlerini derleyip imzalar, `aports/scripts`'i çeker ve `mkimage` ile ISO üretir. İlk derleme internet hızına göre 5–15 dakika sürer.

| Komut | Açıklama |
|---|---|
| `sudo ./build.sh` | ISO üretir |
| `sudo ./build.sh shell` | Build chroot'unda kabuk açar (hata ayıklama için) |
| `sudo ./build.sh clean` | Build ortamını siler |

> `build.sh: /usr/bin/env: 'bash\r'` hatası alırsanız dosyalar CRLF ile kaydedilmiştir: `sed -i 's/\r$//' build.sh`

Alpine üzerinde (gerçek makine veya Alpine WSL) `sudo ./build.sh` chroot kurmadan doğrudan derler.

## Kurulum (HP ProBook 4540s)

1. ISO'yu USB'ye yazın: **Rufus (DD modu)**, **Ventoy** veya `dd`.
2. BIOS (açılışta `F10`):
   - *System Configuration > Boot Options*: USB boot açık. Legacy veya UEFI ikisi de çalışır.
   - Varsa *Wake on LAN* açık.
   - Varsa *Power on when AC detected*: elektrik gelince otomatik açılma (sunucu için ideal).
3. USB'den açın (`F9` boot menüsü) ve `root` ile şifresiz giriş yapın. Canlı sistem RAM'de çalışır.
4. Diske kurun:

   ```sh
   setup-alpine
   ```

   Disk adımında `sys` modunu seçin. Kurulum sırasında bir kullanıcı oluşturup SSH anahtarı ekleyin; root ile şifreli SSH girişi kapalıdır.
5. Yeniden başlatın ve menüyü açın: `lucid`

## lucid kullanımı

```sh
lucid                              # menü
lucid status                       # sistem durumu
lucid apps list                    # uygulamalar
lucid apps install samba           # NAS
lucid share add arsiv /srv/arsiv   # Samba paylaşımı
lucid share user ali               # Samba kullanıcısı
lucid export add /srv/nfs 192.168.1.0/24 rw
lucid apps install jellyfin        # medya sunucusu -> http://ip:8096
lucid fw allow tcp 8080 192.168.1.0/24
lucid power                        # batarya / sıcaklık / kapak
lucid power set battery-shutdown 20
lucid power set battery-minutes 15 # kesintide 15 dk sonra kapan
lucid disks                        # SMART sağlığı
lucid ssh password off             # sadece anahtarla giriş
lucid update
```

### Elektrik kesintisi kancaları

`/etc/lucidos/hooks/<olay>.d/` altına çalıştırılabilir betikler koyun. Olaylar: `ac-lost`, `ac-restored`, `battery-low`, `shutdown`. İlk argüman batarya yüzdesi (veya kapanma nedeni) olur. Örnek: kesintide Telegram bildirimi gönderme, diskleri uyutma.

## Yol haritası

- [ ] QEMU ile otomatik açılış testi (`build.sh test`)
- [ ] Cevap dosyasıyla katılımsız kurulum (`setup-alpine -f`)
- [ ] Daha fazla donanım profili (ThinkPad T420, Dell Latitude E6420 vb.)
- [ ] Ek uygulama modülleri: WireGuard, Pi-hole/AdGuard Home, Home Assistant, Vaultwarden
- [ ] LucidOS paket deposu (çevrimiçi güncellemeler için)
- [ ] Bildirimler (e-posta/Telegram/ntfy) için hazır kancalar
