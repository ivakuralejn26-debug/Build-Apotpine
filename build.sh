#!/bin/sh -e
set -e

HERE="$(cd "$(dirname "$0")" && pwd)"

usage() {
	cat <<EOF
Usage: $0 setup <username>
       $0 build
       $0

Commands:
  setup <username>  Install build dependencies and prepare the user (run as root)
  build             Build the ApotPine ISO (run as non-root)
  no command        Same as build
EOF
}

setup_environment() {
	username="${1:-}"
	[ -n "$username" ] || {
		echo "Specify a non-root username: $0 setup <username>" >&2
		exit 1
	}
	[ "$(id -u)" -eq 0 ] || {
		echo "Setup must be run as root" >&2
		exit 1
	}
	[ "$username" != root ] || {
		echo "The build user must not be root" >&2
		exit 1
	}

	apk add alpine-sdk build-base apk-tools alpine-conf busybox fakeroot \
		syslinux xorriso squashfs-tools mtools dosfstools grub-efi sudo git

	if ! id "$username" >/dev/null 2>&1; then
		adduser -D "$username"
	fi
	if ! id -nG "$username" | tr ' ' '\n' | grep -qx abuild; then
		addgroup "$username" abuild
	fi

	echo "Environment prepared for $username."
	echo "Next, run as $username:"
	echo "  abuild-keygen -a -i"
}

build_iso() {
	VER="$(cut -d. -f1,2 /etc/alpine-release)"
	BRANCH="v$VER"
	MIRROR="${MIRROR:-https://dl-cdn.alpinelinux.org/alpine}"
	APORTS="${APORTS:-$HOME/aports}"
	OUT="${OUT:-$HERE/out}"
	WORK="${WORK:-$HOME/apotpine-work}"
	TAG="${TAG:-$(date +%Y%m%d)}"

	[ "$(id -u)" -ne 0 ] || {
		echo "Do not build ApotPine as root." >&2
		exit 1
	}

	if [ ! -d "$APORTS/.git" ]; then
		git clone --depth=1 --branch "$VER-stable" \
			https://gitlab.alpinelinux.org/alpine/aports.git "$APORTS"
	fi

	cp "$HERE/profile/mkimg.apotpine.sh" "$HERE/profile/genapkovl-apotpine.sh" "$APORTS/scripts/"
	chmod +x "$APORTS/scripts/genapkovl-apotpine.sh"

	export APOTPINE_PKGLIST="$HERE/profile/packages-live.txt"
	export APOTPINE_SYSPKGLIST="$HERE/profile/packages.txt"
	export APOTPINE_INSTALLER_DIR="$HERE/installer"
	export APOTPINE_BRANCH="$BRANCH" APOTPINE_MIRROR="$MIRROR"

	mkdir -p "$OUT" "$WORK"

	# /tmp на небольшой ВМ - tmpfs в памяти: временные файлы mkimage кладём на диск
	export TMPDIR="${TMPDIR:-$HOME/tmp}"
	mkdir -p "$TMPDIR"

	for d in "$WORK" "$OUT"; do
		avail_kb="$(df -Pk "$d" | awk 'NR==2 {print $4}')"
		if [ "${avail_kb:-0}" -lt 4194304 ]; then
			echo "no space available: $d" >&2
			exit 1
		fi
	done

	cd "$APORTS/scripts"
	sh mkimage.sh --tag "$TAG" --outdir "$OUT" --workdir "$WORK" --arch x86_64 \
		--repository "$MIRROR/$BRANCH/main" \
		--repository "$MIRROR/$BRANCH/community" \
		--profile apotpine

	(cd "$OUT" && sha256sum ./*.iso > SHA256SUMS)
	echo "Ready!: $OUT"
}

case "${1:-build}" in
	setup)
		shift
		setup_environment "$@"
		;;
	build)
		[ "$#" -eq 0 ] || shift
		[ "$#" -eq 0 ] || {
			usage >&2
			exit 1
		}
		build_iso
		;;
	-h|--help)
		usage
		;;
	*)
		echo "Unknown command: $1" >&2
		usage >&2
		exit 1
		;;
esac
