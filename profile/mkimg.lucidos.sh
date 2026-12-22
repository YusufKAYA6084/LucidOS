# mkimage profile: LucidOS
# Builds on aports/scripts/mkimg.standard.sh; copied into aports/scripts during build.

profile_lucidos() {
	profile_standard

	title="LucidOS"
	desc="Lightweight server distribution for older hardware.
		Reference machine: HP ProBook 4540s."
	profile_abbrev="lucidos"
	image_ext="iso"
	output_format="iso"
	arch="x86_64"
	hostname="lucidos"

	kernel_flavors="lts"
	kernel_addons=""
	boot_addons="intel-ucode amd-ucode"
	initrd_ucode="/boot/intel-ucode.img /boot/amd-ucode.img"

	apkovl="genapkovl-lucidos.sh"

	# Drop unnecessary defaults inherited from profile_standard
	local _w _out=""
	for _w in $apks; do
		case "$_w" in
		linux-firmware|xtables-addons*|tiny-cloud*|openntpd) ;;
		*) _out="$_out $_w" ;;
		esac
	done
	apks="$_out"

	# LucidOS packages plus offline install prerequisites
	apks="$apks
		lucidos lucidos-hw-${LUCIDOS_HW_PROFILE:-4540s}
		chrony openssh e2fsprogs dosfstools lsblk
		syslinux grub grub-bios grub-efi efibootmgr
		samba nfs-utils"
}
