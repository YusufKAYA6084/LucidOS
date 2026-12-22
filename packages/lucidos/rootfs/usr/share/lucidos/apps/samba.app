# lucid app module: Samba (SMB file sharing)
APP_DESC="Samba - Windows/macOS/Linux file sharing (NAS)"
APP_PKGS="samba"
APP_SERVICES="samba"
APP_PORTS="tcp 139
tcp 445
udp 137
udp 138"
APP_NOTES="Next steps:
  lucid share add archive /srv/archive   # create a share
  lucid share user alice                 # add a samba user
From Windows: \\\\$(hostname)\\archive"

app_post_install() {
	getent group lucidshare >/dev/null 2>&1 || addgroup -S lucidshare
	mkdir -p /etc/samba /var/log/samba
	touch /etc/samba/lucidos-shares.conf
	if ! grep -q '# lucidos-managed' /etc/samba/smb.conf 2>/dev/null; then
		[ -f /etc/samba/smb.conf ] && cp /etc/samba/smb.conf "/etc/samba/smb.conf.orig.$(date +%Y%m%d%H%M%S)"
		cat > /etc/samba/smb.conf <<-EOF
		# lucidos-managed - shares live in /etc/samba/lucidos-shares.conf (lucid share ...)
		[global]
		   workgroup = WORKGROUP
		   server string = LucidOS %h
		   server role = standalone server
		   security = user
		   map to guest = Bad User
		   server min protocol = SMB2_10
		   log file = /var/log/samba/%m.log
		   max log size = 1000
		   load printers = no
		   printing = bsd
		   printcap name = /dev/null
		   disable spoolss = yes
		   use sendfile = yes
		   aio read size = 1
		   aio write size = 1
		   socket options = TCP_NODELAY IPTOS_LOWDELAY

		include = /etc/samba/lucidos-shares.conf
		EOF
	fi
}
