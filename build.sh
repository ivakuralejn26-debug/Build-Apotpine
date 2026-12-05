#!/bin/sh -e
set -e
# Сборка ISO ApotPine на ВМ build (Alpine). Запускать от обычного пользователя из группы abuild.
HERE="$(cd "$(dirname "$0")" && pwd)"
VER="$(cut -d. -f1,2 /etc/alpine-release)"
BRANCH="v$VER"
MIRROR="${MIRROR:-https://dl-cdn.alpinelinux.org/alpine}"
APORTS="${APORTS:-$HOME/aports}"
OUT="${OUT:-$HERE/out}"
WORK="${WORK:-$HOME/apotpine-work}"
TAG="${TAG:-$(date +%Y%m%d)}"

[ "$(id -u)" -ne 0 ] || { echo "Не запускайте от root" >&2; exit 1; }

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

# нужно не меньше 4 ГБ свободного места под рабочий каталог и результат
for d in "$WORK" "$OUT"; do
	avail_kb="$(df -Pk "$d" | awk 'NR==2 {print $4}')"
	if [ "${avail_kb:-0}" -lt 4194304 ]; then
		echo "Мало места в $d: $((${avail_kb:-0} / 1024)) МБ, нужно не меньше 4096 МБ" >&2
		exit 1
	fi
done
cd "$APORTS/scripts"
sh mkimage.sh --tag "$TAG" --outdir "$OUT" --workdir "$WORK" --arch x86_64 \
	--repository "$MIRROR/$BRANCH/main" \
	--repository "$MIRROR/$BRANCH/community" \
	--profile apotpine

( cd "$OUT" && sha256sum ./*.iso > SHA256SUMS )
echo "Готово: $OUT"
