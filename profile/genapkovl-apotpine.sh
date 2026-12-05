#!/bin/sh -e
# Генерирует apkovl: репозитории (main + community), world, службы (sshd), сеть.
HOSTNAME="$1"
[ -n "$HOSTNAME" ] || { echo "usage: $0 hostname" >&2; exit 1; }

BRANCH="${APOTPINE_BRANCH:?}"
MIRROR="${APOTPINE_MIRROR:?}"
PKGLIST="${APOTPINE_PKGLIST:?}"
SYSPKGLIST="${APOTPINE_SYSPKGLIST:?}"

cleanup() { rm -rf "$tmp"; }
makefile() {
	cat > "$3"
	chown "$1" "$3"
	chmod "$2" "$3"
}
rc_add() {
	mkdir -p "$tmp/etc/runlevels/$2"
	ln -sf "/etc/init.d/$1" "$tmp/etc/runlevels/$2/$1"
}

tmp="$(mktemp -d)"
trap cleanup EXIT
mkdir -p "$tmp/etc/apk" "$tmp/etc/network"

makefile root:root 0644 "$tmp/etc/hostname" <<EOF
$HOSTNAME
EOF

# Репозитории: main + community
makefile root:root 0644 "$tmp/etc/apk/repositories" <<EOF
$MIRROR/$BRANCH/main
$MIRROR/$BRANCH/community
EOF

# Пакеты, которые должны стоять в системе
{
	echo "alpine-base"
	grep -vE '^[[:space:]]*(#|$)' "$PKGLIST" | sed 's/[[:space:]]*#.*//'
} | makefile root:root 0644 "$tmp/etc/apk/world"

# Сеть: DHCP на eth0 (пока заглушка, настройку по умолчанию ещё предстоит решить)
makefile root:root 0644 "$tmp/etc/network/interfaces" <<EOF
auto lo
iface lo inet loopback

auto eth0
iface eth0 inet dhcp
EOF

# Службы
rc_add devfs sysinit
rc_add dmesg sysinit
rc_add mdev sysinit
rc_add hwdrivers sysinit
rc_add modloop sysinit

rc_add hwclock boot
rc_add modules boot
rc_add sysctl boot
rc_add hostname boot
rc_add bootmisc boot
rc_add syslog boot

rc_add networking default
rc_add sshd default

rc_add mount-ro shutdown
rc_add killprocs shutdown
rc_add savecache shutdown

# Установщик ApotPine (временно через overlay, пока нет пакета apotpine-conf).
# /usr/local/sbin идёт в PATH раньше /usr/sbin: наши apot-install, setup-apkrepos и passwd
# работают только в live-окружении и в установленную систему не попадают.
INSTALLER_DIR="${APOTPINE_INSTALLER_DIR:?}"
mkdir -p "$tmp/usr/local/sbin" "$tmp/usr/share/apotpine"
makefile root:root 0755 "$tmp/usr/local/sbin/apot-install" < "$INSTALLER_DIR/apot-install"
makefile root:root 0755 "$tmp/usr/local/sbin/setup-apkrepos" < "$INSTALLER_DIR/setup-apkrepos"
makefile root:root 0755 "$tmp/usr/local/sbin/passwd" < "$INSTALLER_DIR/apot-passwd"
makefile root:root 0644 "$tmp/usr/share/apotpine/mirrors.list" < "$INSTALLER_DIR/mirrors.list"
makefile root:root 0644 "$tmp/usr/share/apotpine/packages.txt" < "$SYSPKGLIST"
makefile root:root 0644 "$tmp/usr/share/apotpine/issue.installed" < "$INSTALLER_DIR/issue.installed"
makefile root:root 0644 "$tmp/usr/share/apotpine/motd.installed" < "$INSTALLER_DIR/motd.installed"
makefile root:root 0755 "$tmp/usr/share/apotpine/apot-issue.initd" < "$INSTALLER_DIR/apot-issue.initd"
makefile root:root 0644 "$tmp/usr/share/apotpine/fastfetch.jsonc" < "$INSTALLER_DIR/../branding/fastfetch.jsonc"
makefile root:root 0644 "$tmp/usr/share/apotpine/logo.txt" < "$INSTALLER_DIR/../branding/logo.txt"
makefile root:root 0755 "$tmp/usr/share/apotpine/fastfetch-wrapper" < "$INSTALLER_DIR/../branding/fastfetch-wrapper"

# Приветствие live-системы
makefile root:root 0644 "$tmp/etc/issue" < "$INSTALLER_DIR/issue.live"
makefile root:root 0644 "$tmp/etc/motd" < "$INSTALLER_DIR/motd.live"

tar -c -C "$tmp" etc usr | gzip -9n > "$HOSTNAME.apkovl.tar.gz"
