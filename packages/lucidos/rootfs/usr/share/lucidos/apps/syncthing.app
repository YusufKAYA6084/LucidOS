# lucid uygulama modülü: Syncthing (cihazlar arası dosya eşitleme)
APP_DESC="Syncthing - cihazlar arası dosya eşitleme / yedek"
APP_PKGS="syncthing"
APP_SERVICES="syncthing"
APP_PORTS="tcp 22000
udp 22000
udp 21027"
APP_NOTES="Web arayüzü güvenlik için yalnızca sunucunun kendisinde (127.0.0.1:8384) dinler.
Bilgisayarınızdan erişmek için SSH tüneli:
  ssh -L 8384:127.0.0.1:8384 kullanici@<sunucu-ip>   ->  http://localhost:8384"
