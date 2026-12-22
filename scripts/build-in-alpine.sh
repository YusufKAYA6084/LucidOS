#!/bin/sh
# Alpine içinde (chroot veya gerçek sistem) root olarak çalışır.
# 1) lucidos paketlerini derler (yerel apk deposu)
# 2) aports/scripts/mkimage.sh ile ISO üretir
set -eu

SRC=${LUCIDOS_SRC:?LUCIDOS_SRC tanımlı değil}
eval "$(tr -d '\r' < "$SRC/config/lucidos.conf")"

W=/build
log() { printf '\033[1;36m[lucidos]\033[0m %s\n' "$*"; }

[ "$(id -u)" -eq 0 ] || { echo "root gerekli" >&2; exit 1; }

# ---------------------------------------------------------------- araçlar
log "Build araçları kuruluyor"
apk update
apk add alpine-sdk alpine-conf apk-tools busybox fakeroot git \
	syslinux xorriso squashfs-tools grub grub-efi mtools dosfstools

# ---------------------------------------------------------------- kaynaklar
log "Kaynaklar $W/src içine kopyalanıyor (CRLF temizliği)"
rm -rf "$W/src"
mkdir -p "$W/src"
cp -r "$SRC/packages" "$SRC/profile" "$SRC/overlay" "$SRC/config" "$W/src/"
find "$W/src" -type f -exec sed -i 's/\r$//' {} +

# ---------------------------------------------------------------- imza anahtarı
export PACKAGER="LucidOS Build <build@lucidos.local>"
mkdir -p /root/.abuild
if ! grep -q '^PACKAGER_PRIVKEY=' /root/.abuild/abuild.conf 2>/dev/null; then
	log "apk imzalama anahtarı üretiliyor"
	abuild-keygen -a -i -n
fi
# shellcheck disable=SC1091
. /root/.abuild/abuild.conf
PUBKEY="${PACKAGER_PRIVKEY}.pub"
cp "$PUBKEY" /etc/apk/keys/
mkdir -p "$SRC/keys"
cp "$PUBKEY" "$SRC/keys/" 2>/dev/null || true
export LUCIDOS_PUBKEY="$PUBKEY"

# ---------------------------------------------------------------- paketler
log "lucidos paketleri derleniyor"
rm -rf "$W/repo"
export REPODEST="$W/repo"
cd "$W/src/packages/lucidos"
sed -i "s/^pkgver=.*/pkgver=$LUCIDOS_VERSION/" APKBUILD
abuild -F -r
LOCAL_REPO="$W/repo/packages"
ls "$LOCAL_REPO/$ARCH/"

# ---------------------------------------------------------------- aports/scripts
if [ ! -d "$W/aports/.git" ]; then
	log "aports/scripts indiriliyor (${ALPINE_BRANCH}-stable)"
	git clone --depth=1 --branch "${ALPINE_BRANCH}-stable" --filter=blob:none --sparse \
		https://gitlab.alpinelinux.org/alpine/aports.git "$W/aports"
	git -C "$W/aports" sparse-checkout set scripts
else
	git -C "$W/aports" pull --ff-only --depth=1 || true
fi
cp "$W/src/profile/mkimg.lucidos.sh" "$W/src/profile/genapkovl-lucidos.sh" "$W/aports/scripts/"
chmod +x "$W/aports/scripts/genapkovl-lucidos.sh"

# ---------------------------------------------------------------- ISO
export LUCIDOS_OVERLAY="$W/src/overlay"
export LUCIDOS_HW_PROFILE="$HW_PROFILE"
export LUCIDOS_VERSION LUCIDOS_NAME LUCIDOS_CODENAME

rm -rf "$W/mkwork" "$W/iso"
mkdir -p "$W/mkwork" "$W/iso"

log "ISO oluşturuluyor (mkimage)"
cd "$W/aports/scripts"
sh mkimage.sh \
	--tag "$LUCIDOS_VERSION" \
	--outdir "$W/iso" \
	--workdir "$W/mkwork" \
	--arch "$ARCH" \
	--hostkeys \
	--repository "$ALPINE_MIRROR/v$ALPINE_BRANCH/main" \
	--extra-repository "$ALPINE_MIRROR/v$ALPINE_BRANCH/community" \
	--extra-repository "$LOCAL_REPO" \
	--profile lucidos

mkdir -p "$SRC/out"
for iso in "$W"/iso/*.iso; do
	[ -e "$iso" ] || continue
	cp "$iso" "$SRC/out/"
	( cd "$SRC/out" && sha256sum "${iso##*/}" > "${iso##*/}.sha256" )
	log "Hazır: out/${iso##*/}"
done
