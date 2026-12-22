#!/bin/sh -e
# LucidOS canlı sistem overlay'i (apkovl) üretir.
# mkimage tarafından çağrılır: genapkovl-lucidos.sh <hostname>
# Çıktı: <hostname>.apkovl.tar.gz (çalışma dizinine)

HOSTNAME="$1"
if [ -z "$HOSTNAME" ]; then
	echo "kullanım: $0 hostname" >&2
	exit 1
fi

cleanup() { rm -rf "$tmp"; }

makefile() {
	OWNER="$1"; PERMS="$2"; FILENAME="$3"
	cat > "$FILENAME"
	chown "$OWNER" "$FILENAME"
	chmod "$PERMS" "$FILENAME"
}

rc_add() {
	mkdir -p "$tmp"/etc/runlevels/"$2"
	ln -sf /etc/init.d/"$1" "$tmp"/etc/runlevels/"$2"/"$1"
}

tmp="$(mktemp -d)"
trap cleanup EXIT

# Statik overlay dosyaları (motd, issue, network...)
if [ -n "${LUCIDOS_OVERLAY:-}" ] && [ -d "$LUCIDOS_OVERLAY/etc" ]; then
	cp -r "$LUCIDOS_OVERLAY"/etc "$tmp"/
fi
mkdir -p "$tmp"/etc/apk

makefile root:root 0644 "$tmp"/etc/hostname <<EOF
$HOSTNAME
EOF

makefile root:root 0644 "$tmp"/etc/apk/world <<EOF
alpine-base
lucidos
lucidos-hw-${LUCIDOS_HW_PROFILE:-4540s}
EOF

# os-release markalama
makefile root:root 0644 "$tmp"/etc/os-release <<EOF
NAME="${LUCIDOS_NAME:-LucidOS}"
ID=lucidos
ID_LIKE=alpine
VERSION_ID=${LUCIDOS_VERSION:-0.0.0}
VERSION="${LUCIDOS_VERSION:-0.0.0} (${LUCIDOS_CODENAME:-dev})"
PRETTY_NAME="${LUCIDOS_NAME:-LucidOS} ${LUCIDOS_VERSION:-0.0.0}"
HOME_URL="https://github.com/lucidos"
EOF

# sysinit
rc_add devfs sysinit
rc_add dmesg sysinit
rc_add mdev sysinit
rc_add hwdrivers sysinit
rc_add modloop sysinit

# boot
rc_add hwclock boot
rc_add modules boot
rc_add sysctl boot
rc_add hostname boot
rc_add bootmisc boot
rc_add syslog boot
rc_add networking boot
rc_add lucid-zram boot
rc_add lucid-firewall boot

# default
rc_add acpid default
rc_add crond default
rc_add chronyd default
rc_add tlp default
rc_add smartd default
rc_add lucid-power default
rc_add lucid-guard default

# shutdown
rc_add mount-ro shutdown
rc_add killprocs shutdown
rc_add savecache shutdown

tar -c -C "$tmp" etc | gzip -9n > "$HOSTNAME".apkovl.tar.gz
