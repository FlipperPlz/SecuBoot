#!/bin/bash

. /etc/secuboot/config.sh

if [ ! -f /run/secuboot/dev ] || [ ! -f /run/secuboot/path ]; then
    echo "SecuBoot metadata not found. No sync needed."
    exit 0
fi

USB_DEV=$(cat /run/secuboot/dev)
USB_PATH=$(cat /run/secuboot/path)
TYPE=$(cat /run/secuboot/type)
BOOT_MNT="/boot"

sync

if [ "$TYPE" = "gpg" ]; then
    BOOT_IMAGE="/run/secuboot/boot.img"
    if [ ! -f "$BOOT_IMAGE" ]; then
        echo "Decrypted image file not found. Skipping sync."
        exit 0
    fi

    echo "SecuBoot: Re-encrypting /boot and saving to $USB_DEV..."
    TEMP_GPG="/tmp/boot.img.gpg.new"
    
    GPG_CMD="gpg --batch --yes"
    if [ -n "$SB_GPG_RECIPIENT" ]; then
        GPG_CMD="$GPG_CMD --recipient $SB_GPG_RECIPIENT --encrypt"
    else
        GPG_CMD="$GPG_CMD --symmetric"
    fi
    
    $GPG_CMD --output "$TEMP_GPG" "$BOOT_IMAGE"
    
    if [ $? -eq 0 ]; then
        USB_MNT="/run/secuboot/usb"
        mount -o remount,rw "$USB_MNT" 2>/dev/null
        cp "$TEMP_GPG" "$USB_MNT/$USB_PATH"
        sync
        rm "$TEMP_GPG"
        echo "SecuBoot: Persistence sync complete."
    else
        echo "SecuBoot: Encryption failed!"
        exit 1
    fi

elif [ "$TYPE" = "iso" ]; then
    UPPER_DIR="/run/secuboot/upper"
    if [ -d "$UPPER_DIR" ] && [ "$(ls -A "$UPPER_DIR")" ]; then
        echo "SecuBoot: Syncing changes back to ISO on $USB_DEV..."
        USB_MNT="/run/secuboot/usb"
        ISO_FILE="$USB_MNT/$USB_PATH"

        mount -o remount,rw "$USB_MNT" 2>/dev/null
        xorriso -dev "$ISO_FILE" -boot_image any replay -map "$UPPER_DIR" /boot -commit
        
        if [ $? -eq 0 ]; then
            echo "SecuBoot: ISO update complete."
        else
            echo "SecuBoot: ISO update failed! (Is xorriso installed?)"
            exit 1
        fi
    else
        echo "SecuBoot: No changes to /boot. Skipping ISO update."
    fi
fi
