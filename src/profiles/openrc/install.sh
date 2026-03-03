#!/bin/bash
set -e

cd "$(dirname "$0")"

DESTDIR="${1:-/}"

echo "SecuBoot: Installing OpenRC profile to ${DESTDIR}..."

mkdir -p "${DESTDIR}/usr/bin"
mkdir -p "${DESTDIR}/etc/init.d"
mkdir -p "${DESTDIR}/etc/secuboot"

if [ -f "usr/bin/secuboot-sync.sh" ]; then
    echo "Installing secuboot-sync script..."
    cp "usr/bin/secuboot-sync.sh" "${DESTDIR}/usr/bin/secuboot-sync"
    chmod 755 "${DESTDIR}/usr/bin/secuboot-sync"
else
    echo "Error: usr/bin/secuboot-sync.sh not found!"
    exit 1
fi

if [ -f "etc/init.d/secuboot-sync" ]; then
    echo "Installing secuboot-sync init script..."
    cp "etc/init.d/secuboot-sync" "${DESTDIR}/etc/init.d/"
    chmod 755 "${DESTDIR}/etc/init.d/secuboot-sync"
else
    echo "Error: etc/init.d/secuboot-sync not found!"
    exit 1
fi

if [ ! -f "${DESTDIR}/etc/secuboot/config.sh" ]; then
    if [ -f "../../apkovl/config.sh" ]; then
        echo "Installing default config.sh from repository..."
        cp "../../apkovl/config.sh" "${DESTDIR}/etc/secuboot/"
        chmod 644 "${DESTDIR}/etc/secuboot/config.sh"
    elif [ -f "../../secuboot/config.sh" ]; then
        echo "Installing default config.sh from repository (old path)..."
        cp "../../secuboot/config.sh" "${DESTDIR}/etc/secuboot/"
        chmod 644 "${DESTDIR}/etc/secuboot/config.sh"
    else
        echo "Warning: /etc/secuboot/config.sh not found and not available in repo. Manual configuration may be required."
    fi
fi

if [ "${DESTDIR}" = "/" ]; then
    if command -v rc-update >/dev/null 2>&1; then
        echo "Enabling secuboot-sync service..."
        rc-update add secuboot-sync default
        echo "Service enabled."
    else
        echo "Warning: rc-update not found. Please enable secuboot-sync service manually."
    fi
fi

echo "SecuBoot OpenRC profile installation complete."
