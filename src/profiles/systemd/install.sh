#!/bin/bash
set -e

cd "$(dirname "$0")"

DESTDIR="${1:-/}"

echo "SecuBoot: Installing systemd profile to ${DESTDIR}..."

mkdir -p "${DESTDIR}/usr/bin"
mkdir -p "${DESTDIR}/etc/systemd/system"
mkdir -p "${DESTDIR}/etc/secuboot"

if [ -f "usr/bin/secuboot-sync.sh" ]; then
    echo "Installing secuboot-sync script..."
    cp "usr/bin/secuboot-sync.sh" "${DESTDIR}/usr/bin/secuboot-sync"
    chmod 755 "${DESTDIR}/usr/bin/secuboot-sync"
else
    echo "Error: usr/bin/secuboot-sync.sh not found!"
    exit 1
fi

if [ -f "etc/systemd/system/secuboot-sync.service" ]; then
    echo "Installing secuboot-sync.service..."
    cp "etc/systemd/system/secuboot-sync.service" "${DESTDIR}/etc/systemd/system/"
    chmod 644 "${DESTDIR}/etc/systemd/system/secuboot-sync.service"
else
    echo "Error: etc/systemd/system/secuboot-sync.service not found!"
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
    if command -v systemctl >/dev/null 2>&1; then
        echo "Enabling secuboot-sync.service..."
        systemctl daemon-reload
        systemctl enable secuboot-sync.service
        echo "Service enabled."
    else
        echo "Warning: systemctl not found. Please enable secuboot-sync.service manually."
    fi
fi

echo "SecuBoot systemd profile installation complete."
