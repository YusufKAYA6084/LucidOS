# lucid uygulama modülü: Jellyfin medya sunucusu
APP_DESC="Jellyfin - film/dizi/müzik medya sunucusu"
APP_PKGS="jellyfin jellyfin-web libva-intel-driver"
APP_SERVICES="jellyfin"
APP_PORTS="tcp 8096
udp 7359
udp 1900"
APP_NOTES="Arayüz: http://<sunucu-ip>:8096
HP ProBook 4540s notu (Ivy Bridge, HD 4000):
  - Donanım hızlandırma: Panel > Oynatma > VAAPI, aygıt /dev/dri/renderD128
  - HD 4000 yalnızca H.264/MPEG-2 kodlayabilir; HEVC/AV1 dönüştürme yazılımla yapılır ve
    çift çekirdekli CPU'yu zorlar. İstemcilerde 'doğrudan oynatma' tercih edin."

app_post_install() {
	for g in video render; do
		getent group "$g" >/dev/null 2>&1 && addgroup jellyfin "$g" 2>/dev/null
	done
	return 0
}
