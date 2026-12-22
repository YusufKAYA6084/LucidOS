# lucid app module: NFS server
APP_DESC="NFS - Linux/Unix network filesystem (NAS)"
APP_PKGS="nfs-utils"
APP_SERVICES="nfs"
APP_PORTS="tcp 2049"
APP_NOTES="Only NFSv4 (tcp 2049) is opened in the firewall.
  lucid export add /srv/nfs 192.168.1.0/24 rw
Client: mount -t nfs4 $(hostname):/srv/nfs /mnt"

app_post_install() {
	touch /etc/exports
}
