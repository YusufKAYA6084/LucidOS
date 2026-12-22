#!/bin/sh
# Runs as root inside Alpine (chroot or native).
# 1) Builds lucidos APK packages into a local repo
# 2) Builds the ISO via aports/scripts/mkimage.sh
# 3) Copies ISO, checksums, and APK packages to $SRC/out/
set -eu

SRC=${LUCIDOS_SRC:?LUCIDOS_SRC is not set}
eval "$(tr -d '\r' < "$SRC/config/lucidos.conf")"

W=/build
log() { printf '\033[1;36m[lucidos]\033[0m %s\n' "$*"; }

[ "$(id -u)" -eq 0 ] || { echo "must run as root" >&2; exit 1; }

# ---------------------------------------------------------------- tools
log "Installing build dependencies"
apk update
apk add alpine-sdk alpine-conf apk-tools busybox fakeroot git \
	syslinux xorriso squashfs-tools grub grub-efi mtools dosfstools su-exec

# ---------------------------------------------------------------- sources
log "Staging sources into $W/src (normalizing line endings)"
rm -rf "$W/src"
mkdir -p "$W/src"
cp -r "$SRC/packages" "$SRC/profile" "$SRC/overlay" "$SRC/config" "$W/src/"
find "$W/src" -type f -exec sed -i 's/\r$//' {} +

# ---------------------------------------------------------------- signing key
export PACKAGER="LucidOS Build <build@lucidos.local>"
mkdir -p /root/.abuild
if ! grep -q '^PACKAGER_PRIVKEY=' /root/.abuild/abuild.conf 2>/dev/null; then
	log "Generating APK signing key"
	abuild-keygen -a -n
fi
# shellcheck disable=SC1091
. /root/.abuild/abuild.conf
PUBKEY="${PACKAGER_PRIVKEY}.pub"
cp "$PUBKEY" /etc/apk/keys/
mkdir -p "$SRC/keys"
cp "$PUBKEY" "$SRC/keys/" 2>/dev/null || true
export LUCIDOS_PUBKEY="$PUBKEY"

# ---------------------------------------------------------------- packages
log "Building lucidos APK packages"
rm -rf "$W/repo"
export REPODEST="$W/repo"
cd "$W/src/packages/lucidos"
sed -i "s/^pkgver=.*/pkgver=$LUCIDOS_VERSION/" APKBUILD
abuild -F -r
LOCAL_REPO="$W/repo/packages"
ls -la "$LOCAL_REPO/$ARCH/" 2>/dev/null || true
ls -la "$LOCAL_REPO/noarch/" 2>/dev/null || true

# ---------------------------------------------------------------- aports/scripts
if [ ! -d "$W/aports/.git" ]; then
	log "Cloning aports/scripts (${ALPINE_BRANCH}-stable)"
	git clone --depth=1 --branch "${ALPINE_BRANCH}-stable" --filter=blob:none --sparse \
		https://github.com/alpinelinux/aports.git "$W/aports"
	git -C "$W/aports" sparse-checkout set scripts
else
	git -C "$W/aports" pull --ff-only --depth=1 || true
fi
cp "$W/src/profile/mkimg.lucidos.sh" "$W/src/profile/genapkovl-lucidos.sh" "$W/aports/scripts/"
chmod +x "$W/aports/scripts/genapkovl-lucidos.sh"

# ---------------------------------------------------------------- ISO
# mkimage.sh invokes apk with --usermode, which apk-tools refuses as root.
# Run it as a dedicated unprivileged user with access to the signing key.
if ! id builder >/dev/null 2>&1; then
	adduser -D -G abuild builder
fi
rm -rf /home/builder/.abuild
cp -r /root/.abuild /home/builder/.abuild
sed -i 's|/root/.abuild|/home/builder/.abuild|g' /home/builder/.abuild/abuild.conf
chown -R builder:abuild /home/builder/.abuild
chmod -R a+rX "$W/src/overlay"
chown -R builder:abuild "$W/aports" "$W/repo"

rm -rf "$W/mkwork" "$W/iso"
mkdir -p "$W/mkwork" "$W/iso"
chown builder:abuild "$W/mkwork" "$W/iso"

log "Building ISO image (mkimage)"
su-exec builder env \
	HOME=/home/builder \
	LUCIDOS_OVERLAY="$W/src/overlay" \
	LUCIDOS_HW_PROFILE="$HW_PROFILE" \
	LUCIDOS_VERSION="$LUCIDOS_VERSION" \
	LUCIDOS_NAME="$LUCIDOS_NAME" \
	LUCIDOS_CODENAME="$LUCIDOS_CODENAME" \
	sh -c "cd '$W/aports/scripts' && sh mkimage.sh \
		--tag '$LUCIDOS_VERSION' \
		--outdir '$W/iso' \
		--workdir '$W/mkwork' \
		--arch '$ARCH' \
		--hostkeys \
		--repository '$ALPINE_MIRROR/v$ALPINE_BRANCH/main' \
		--repository '$ALPINE_MIRROR/v$ALPINE_BRANCH/community' \
		--repository '$LOCAL_REPO' \
		--profile lucidos"

# ---------------------------------------------------------------- export
rm -rf "$SRC/out"
mkdir -p "$SRC/out/packages"

for iso in "$W"/iso/*.iso; do
	[ -e "$iso" ] || continue
	cp "$iso" "$SRC/out/"
	( cd "$SRC/out" && sha256sum "${iso##*/}" > "${iso##*/}.sha256" )
	log "ISO ready: out/${iso##*/}"
done

for dir in "$LOCAL_REPO/$ARCH" "$LOCAL_REPO/noarch"; do
	[ -d "$dir" ] || continue
	for f in "$dir"/*.apk "$dir"/APKINDEX.tar.gz; do
		[ -e "$f" ] || continue
		cp "$f" "$SRC/out/packages/"
	done
done
cp "$PUBKEY" "$SRC/out/packages/" 2>/dev/null || true

if ls "$SRC/out/packages/"*.apk >/dev/null 2>&1; then
	( cd "$SRC/out/packages" && sha256sum *.apk > SHA256SUMS )
	log "Packages ready: out/packages/"
fi
