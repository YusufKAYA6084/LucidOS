#!/usr/bin/env bash
# LucidOS ISO build betiği
#   Alpine üzerinde: doğrudan derler
#   Diğer Linux / WSL2 (Ubuntu, Debian): Alpine minirootfs chroot'u kurup içinde derler
#
# Kullanım: sudo ./build.sh [iso|shell|clean]
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1090
eval "$(tr -d '\r' < "$HERE/config/lucidos.conf")"

log() { printf '\033[1;36m[lucidos]\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m[hata]\033[0m %s\n' "$*" >&2; exit 1; }

CMD="${1:-iso}"
CHROOT="$BUILD_ROOT/chroot"

[ "$(id -u)" -eq 0 ] || die "root olarak çalıştırın: sudo ./build.sh $CMD"

case "$CMD" in
	iso|shell|clean) ;;
	-h|--help|help)
		echo "Kullanım: sudo ./build.sh [iso|shell|clean]"
		echo "  iso    ISO üretir (varsayılan) -> out/"
		echo "  shell  build chroot'unda kabuk açar"
		echo "  clean  build chroot'unu siler"
		exit 0 ;;
	*) die "bilinmeyen komut: $CMD" ;;
esac

# --- Alpine üzerinde doğrudan çalış ---
if [ -f /etc/alpine-release ] && [ "$CMD" = iso ]; then
	log "Alpine $(cat /etc/alpine-release) tespit edildi, doğrudan derleniyor"
	exec env LUCIDOS_SRC="$HERE" sh -c "tr -d '\r' < '$HERE/scripts/build-in-alpine.sh' > /tmp/lucid-build.sh && sh /tmp/lucid-build.sh"
fi

umount_chroot() {
	for m in src dev sys proc; do
		if mountpoint -q "$CHROOT/$m" 2>/dev/null; then
			umount -lR "$CHROOT/$m" 2>/dev/null || true
		fi
	done
}

if [ "$CMD" = clean ]; then
	umount_chroot
	log "$BUILD_ROOT siliniyor"
	rm -rf --one-file-system "$BUILD_ROOT"
	exit 0
fi

setup_chroot() {
	mkdir -p "$BUILD_ROOT"
	if [ ! -f "$CHROOT/etc/alpine-release" ]; then
		local url="$ALPINE_MIRROR/v$ALPINE_BRANCH/releases/$ARCH/alpine-minirootfs-$ALPINE_RELEASE-$ARCH.tar.gz"
		log "Alpine minirootfs indiriliyor: $url"
		if command -v curl >/dev/null; then
			curl -fL --retry 3 -o "$BUILD_ROOT/minirootfs.tar.gz" "$url"
		elif command -v wget >/dev/null; then
			wget -O "$BUILD_ROOT/minirootfs.tar.gz" "$url"
		else
			die "curl veya wget gerekli (sudo apt install curl)"
		fi
		mkdir -p "$CHROOT"
		tar -xzf "$BUILD_ROOT/minirootfs.tar.gz" -C "$CHROOT"
		rm -f "$BUILD_ROOT/minirootfs.tar.gz"
	fi
	cp -L /etc/resolv.conf "$CHROOT/etc/resolv.conf"
}

mount_chroot() {
	mountpoint -q "$CHROOT/proc" || mount -t proc proc "$CHROOT/proc"
	mountpoint -q "$CHROOT/sys"  || { mount --rbind /sys "$CHROOT/sys"; mount --make-rslave "$CHROOT/sys"; }
	mountpoint -q "$CHROOT/dev"  || { mount --rbind /dev "$CHROOT/dev"; mount --make-rslave "$CHROOT/dev"; }
	mkdir -p "$CHROOT/src"
	mountpoint -q "$CHROOT/src"  || mount --bind "$HERE" "$CHROOT/src"
}

setup_chroot
trap umount_chroot EXIT
mount_chroot

CHROOT_ENV=(/usr/bin/env -i HOME=/root TERM="${TERM:-xterm}" PATH=/usr/sbin:/usr/bin:/sbin:/bin LUCIDOS_SRC=/src)

if [ "$CMD" = shell ]; then
	log "chroot kabuğu (çıkmak için: exit)"
	chroot "$CHROOT" "${CHROOT_ENV[@]}" /bin/sh -l
	exit 0
fi

log "Alpine chroot içinde derleme başlıyor"
chroot "$CHROOT" "${CHROOT_ENV[@]}" /bin/sh -c \
	"tr -d '\r' < /src/scripts/build-in-alpine.sh > /tmp/lucid-build.sh && sh /tmp/lucid-build.sh"

log "Bitti. ISO: $HERE/out/"
ls -lh "$HERE/out/" 2>/dev/null || true
