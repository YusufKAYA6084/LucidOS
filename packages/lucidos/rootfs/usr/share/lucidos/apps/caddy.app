# lucid app module: Caddy (web server / reverse proxy with automatic HTTPS)
APP_DESC="Caddy - web server and reverse proxy (auto HTTPS)"
APP_PKGS="caddy"
APP_SERVICES="caddy"
APP_PORTS="tcp 80
tcp 443"
APP_NOTES="Config: /etc/caddy/Caddyfile (reload with: rc-service caddy reload)
Example - proxy Jellyfin on a domain:
  media.example.com {
      reverse_proxy 127.0.0.1:8096
  }"

app_post_install() {
	[ -f /etc/caddy/Caddyfile ] && grep -q 'lucidos' /etc/caddy/Caddyfile && return 0
	mkdir -p /etc/caddy /srv/www
	[ -f /etc/caddy/Caddyfile ] && cp /etc/caddy/Caddyfile /etc/caddy/Caddyfile.orig
	cat > /etc/caddy/Caddyfile <<-EOF
	# lucidos - Caddy configuration
	:80 {
	    root * /srv/www
	    file_server
	}

	# media.example.com {
	#     reverse_proxy 127.0.0.1:8096
	# }
	EOF
	[ -f /srv/www/index.html ] || echo "<h1>LucidOS $(hostname)</h1>" > /srv/www/index.html
}
