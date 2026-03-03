#!/bin/sh

. /etc/secuboot/config.sh

# shellcheck disable=SC2034
profile_secuboot() {
  profile_base
  title="${SB_TITLE:-SecuBoot}"
  desc="Minimal GPG-encrypted one-time EFI bootloader installer"
  output_format="iso"
  image_ext="iso"
  arch="x86 x86_64"
  syslinux_serial="0 115200"
  kernel_cmdline="console=tty0 console=ttyS0,115200 quiet init=/etc/secuboot/init.secuboot"
  [ "$SB_VERBOSE" = "yes" ] && kernel_cmdline="$kernel_cmdline loglevel=7"
  
  hostname="${SB_HOSTNAME:-$hostname}"
  
  apks="alpine-base apk-cron gpg gpg-agent busybox doas openssl efibootmgr gnupg e2fsprogs dosfstools coreutils"
  [ "$SB_SMARTCARD" = "yes" ] && apks="$apks pcsc-lite ccid opensc"
  apks="$apks $SB_APKS"

  apkovl="./genapkovl-secuboot.sh"
}
