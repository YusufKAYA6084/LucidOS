# lucid uygulama modülü: Caddy (ters vekil sunucu / web sunucusu, otomatik HTTPS)
APP_DESC="Caddy - web sunucusu ve ters vekil (otomatik HTTPS)"
APP_PKGS="caddy"
APP_SERVICES="caddy"
APP_PORTS="tcp 80
tcp 443"
APP_NOTES="Yapılandırma: /etc/caddy/Caddyfile  (değişiklikten sonra: rc-service caddy reload)
Örnek - Jellyfin'i alan adıyla yayınla:
  medya.ornek.com {
      reverse_proxy 127.0.0.1:8096
  }"

app_post_install() {
	[ -f /etc/caddy/Caddyfile ] && grep -q 'lucidos' /etc/caddy/Caddyfile && return 0
	mkdir -p /etc/caddy /srv/www
	[ -f /etc/caddy/Caddyfile ] && cp /etc/caddy/Caddyfile /etc/caddy/Caddyfile.orig
	cat > /etc/caddy/Caddyfile <<-EOF
	# lucidos - Caddy yapılandırması
	:80 {
	    root * /srv/www
	    file_server
	}

	# medya.ornek.com {
	#     reverse_proxy 127.0.0.1:8096
	# }
	EOF
	[ -f /srv/www/index.html ] || echo "<h1>LucidOS $(hostname)</h1>" > /srv/www/index.html
}
