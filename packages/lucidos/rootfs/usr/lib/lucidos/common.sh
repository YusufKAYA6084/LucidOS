# /usr/lib/lucidos/common.sh - LucidOS ortak fonksiyonlar (POSIX sh / busybox ash)

LUCID_CONF=${LUCID_CONF:-/etc/lucidos/lucid.conf}
LUCID_RUN=/run/lucidos

lucid_load_conf() {
	ZRAM_ENABLE=yes; ZRAM_PERCENT=50; ZRAM_ALGO=zstd; ZRAM_PRIORITY=100
	BATTERY_GUARD=yes; BATTERY_WARN_PCT=30; BATTERY_SHUTDOWN_PCT=15; BATTERY_MAX_MINUTES=0
	LID_ACTION=backlight-off
	THERMAL_GUARD=yes; TEMP_WARN=85; TEMP_CRIT=97; TEMP_CRIT_CHECKS=3
	GUARD_INTERVAL=20
	HDD_SCHEDULER=mq-deadline; SSD_SCHEDULER=none; HDD_READAHEAD_KB=1024; HDD_APM=254
	CONSOLE_BLANK_MIN=2
	WOL_ENABLE=yes
	FIREWALL_ENABLE=yes; FIREWALL_ALLOW_PING=yes
	# shellcheck disable=SC1090
	[ -r "$LUCID_CONF" ] && . "$LUCID_CONF"
	return 0
}
lucid_load_conf

is_yes() {
	case "$1" in [Yy][Ee][Ss]|[Yy]|1|[Tt][Rr][Uu][Ee]|[Oo][Nn]) return 0 ;; esac
	return 1
}

is_num() {
	case "$1" in ''|*[!0-9]*) return 1 ;; esac
	return 0
}

lucid_log() {
	logger -t lucidos -p "daemon.${2:-info}" "$1" 2>/dev/null
	return 0
}

lucid_notify() {
	lucid_log "$1" "${2:-notice}"
	if command -v wall >/dev/null 2>&1; then
		printf 'LucidOS: %s\n' "$1" | wall 2>/dev/null
	fi
	return 0
}

# conf_set KEY VALUE  -> lucid.conf içinde anahtarı güncelle/ekle
conf_set() {
	if grep -q "^$1=" "$LUCID_CONF" 2>/dev/null; then
		sed -i "s|^$1=.*|$1=$2|" "$LUCID_CONF"
	else
		printf '%s=%s\n' "$1" "$2" >> "$LUCID_CONF"
	fi
}

# /etc/lucidos/hooks/<olay>.d/* altındaki çalıştırılabilirleri çalıştır
lucid_run_hooks() {
	local d h
	d=/etc/lucidos/hooks/$1.d
	[ -d "$d" ] || return 0
	for h in "$d"/*; do
		[ -f "$h" ] && [ -x "$h" ] || continue
		if command -v timeout >/dev/null 2>&1; then
			timeout 60 "$h" "$2" >/dev/null 2>&1
		else
			"$h" "$2" >/dev/null 2>&1
		fi
	done
	return 0
}

# ---------------------------------------------------------------- güç kaynağı
# ps_find <Battery|Mains>
ps_find() {
	local p
	for p in /sys/class/power_supply/*; do
		[ -r "$p/type" ] || continue
		[ "$(cat "$p/type" 2>/dev/null)" = "$1" ] || continue
		# kablosuz mouse vb. cihaz bataryalarını atla
		if [ -r "$p/scope" ] && [ "$(cat "$p/scope" 2>/dev/null)" = Device ]; then
			continue
		fi
		if [ "$1" = Battery ] && [ -r "$p/present" ] && [ "$(cat "$p/present" 2>/dev/null)" != 1 ]; then
			continue
		fi
		echo "$p"
		return 0
	done
	return 1
}

bat_dir() { ps_find Battery; }

# 1 = prizde, 0 = bataryada, unknown = AC adaptörü bilgisi yok (masaüstü)
ac_online() {
	local a
	a=$(ps_find Mains) || { echo unknown; return 0; }
	cat "$a/online" 2>/dev/null || echo unknown
}

bat_capacity() {
	local b pre n f
	b=$(bat_dir) || return 1
	if [ -r "$b/capacity" ]; then
		cat "$b/capacity"
		return 0
	fi
	for pre in energy charge; do
		if [ -r "$b/${pre}_now" ] && [ -r "$b/${pre}_full" ]; then
			n=$(cat "$b/${pre}_now"); f=$(cat "$b/${pre}_full")
			if is_num "$n" && is_num "$f" && [ "$f" -gt 0 ]; then
				echo $((n * 100 / f))
				return 0
			fi
		fi
	done
	return 1
}

bat_status() {
	local b
	b=$(bat_dir) || return 1
	cat "$b/status" 2>/dev/null || echo Unknown
}

# Batarya sağlığı: tam kapasite / tasarım kapasitesi (%)
bat_health() {
	local b pre f d
	b=$(bat_dir) || return 1
	for pre in energy charge; do
		if [ -r "$b/${pre}_full" ] && [ -r "$b/${pre}_full_design" ]; then
			f=$(cat "$b/${pre}_full"); d=$(cat "$b/${pre}_full_design")
			if is_num "$f" && is_num "$d" && [ "$d" -gt 0 ]; then
				echo $((f * 100 / d))
				return 0
			fi
		fi
	done
	return 1
}

# ---------------------------------------------------------------- sıcaklık
# CPU sıcaklığı (°C). Önce coretemp/k10temp, yoksa thermal_zone.
cpu_temp() {
	local h n f t max=0
	for h in /sys/class/hwmon/hwmon*; do
		n=$(cat "$h/name" 2>/dev/null)
		case "$n" in coretemp|k10temp|k8temp|zenpower) ;; *) continue ;; esac
		for f in "$h"/temp*_input; do
			t=$(cat "$f" 2>/dev/null)
			is_num "$t" && [ "$t" -gt "$max" ] && max=$t
		done
	done
	if [ "$max" -eq 0 ]; then
		for f in /sys/class/thermal/thermal_zone*/temp; do
			t=$(cat "$f" 2>/dev/null)
			is_num "$t" && [ "$t" -gt "$max" ] && max=$t
		done
	fi
	if [ "$max" -gt 0 ]; then echo $((max / 1000)); else echo "?"; fi
}

# ---------------------------------------------------------------- kapak
lid_state() {
	local f
	for f in /proc/acpi/button/lid/*/state; do
		[ -r "$f" ] || continue
		awk '{print $2}' "$f"
		return 0
	done
	echo none
}

is_live() {
	awk '$2 == "/" && $3 == "tmpfs" {found=1} END {exit !found}' /proc/mounts
}
