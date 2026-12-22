# lucid app module: Jellyfin media server
APP_DESC="Jellyfin - media server for movies, TV, and music"
APP_PKGS="jellyfin jellyfin-web libva-intel-driver"
APP_SERVICES="jellyfin"
APP_PORTS="tcp 8096
udp 7359
udp 1900"
APP_NOTES="Web UI: http://<server-ip>:8096
HP ProBook 4540s note (Ivy Bridge, HD 4000):
  - Hardware acceleration: Dashboard > Playback > VAAPI, device /dev/dri/renderD128
  - HD 4000 only accelerates H.264/MPEG-2. HEVC/AV1 transcoding runs in software
    and will saturate a dual-core CPU; prefer direct play."

app_post_install() {
	for g in video render; do
		getent group "$g" >/dev/null 2>&1 && addgroup jellyfin "$g" 2>/dev/null
	done
	return 0
}
