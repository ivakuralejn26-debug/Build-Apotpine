USER_NAME="${1:?Specify a non-root username}"
apk add alpine-sdk build-base apk-tools alpine-conf busybox fakeroot \
	syslinux xorriso squashfs-tools mtools dosfstools grub-efi sudo git
adduser "$USER_NAME" abuild
echo "Next, under the user $USER_NAME: abuild-keygen -a -i"
