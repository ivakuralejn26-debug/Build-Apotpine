# Профиль mkimage для ApotPine. Копируется в aports/scripts/ скриптом build.sh.

profile_apotpine() {
	profile_standard
	profile_abbrev="apot"
	title="ApotPine"
	desc="ApotPine - NAS OS based on Alpine Linux"
	arch="x86_64"
	kernel_flavors="lts"
	kernel_addons=""
	hostname="apotpine"
	apkovl="genapkovl-apotpine.sh"
	apks="$apks $(grep -vE '^[[:space:]]*(#|$)' "${APOTPINE_PKGLIST:?}" | sed 's/[[:space:]]*#.*//' | tr '\n' ' ')"
}
