# lucid uygulama modülü: NFS sunucusu
APP_DESC="NFS - Linux/Unix ağ dosya sistemi (NAS)"
APP_PKGS="nfs-utils"
APP_SERVICES="nfs"
APP_PORTS="tcp 2049"
APP_NOTES="Güvenlik duvarında yalnızca NFSv4 (tcp 2049) açıldı.
  lucid export add /srv/nfs 192.168.1.0/24 rw
İstemci: mount -t nfs4 $(hostname):/srv/nfs /mnt"

app_post_install() {
	touch /etc/exports
}
