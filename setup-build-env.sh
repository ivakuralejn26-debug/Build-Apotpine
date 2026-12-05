#!/bin/sh -e
# Запускать на ВМ build от root один раз: ./setup-build-env.sh <имя_пользователя>
USER_NAME="${1:?укажите имя обычного пользователя}"
apk add alpine-sdk build-base apk-tools alpine-conf busybox fakeroot \
	syslinux xorriso squashfs-tools mtools dosfstools grub-efi sudo git
adduser "$USER_NAME" abuild
echo "Дальше под пользователем $USER_NAME: abuild-keygen -a -i"
