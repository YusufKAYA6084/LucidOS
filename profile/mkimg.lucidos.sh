# mkimage profili: LucidOS
# aports/scripts/mkimg.standard.sh üzerine kurulur; build sırasında aports/scripts içine kopyalanır.

profile_lucidos() {
	profile_standard

	title="LucidOS"
	desc="Eski donanımlar için hafif sunucu dağıtımı.
		Referans donanım: HP ProBook 4540s."
	profile_abbrev="lucidos"
	image_ext="iso"
	output_format="iso"
	arch="x86_64"
	hostname="lucidos"

	kernel_flavors="lts"
	# xtables-addons gereksiz (nftables kullanıyoruz)
	kernel_addons=""
	boot_addons="intel-ucode amd-ucode"
	initrd_ucode="/boot/intel-ucode.img /boot/amd-ucode.img"

	apkovl="genapkovl-lucidos.sh"

	# standard profilinden gelen gereksizleri ayıkla
	local _w _out=""
	for _w in $apks; do
		case "$_w" in
		linux-firmware|xtables-addons*|tiny-cloud*|openntpd) ;;
		*) _out="$_out $_w" ;;
		esac
	done
	apks="$_out"

	# LucidOS paketleri + kurulumda ihtiyaç duyulanlar (çevrimdışı kurulum için ISO'da)
	apks="$apks
		lucidos lucidos-hw-${LUCIDOS_HW_PROFILE:-4540s}
		chrony openssh e2fsprogs dosfstools lsblk
		syslinux grub grub-bios grub-efi efibootmgr
		samba nfs-utils"
}
