#!/bin/sh -e

. /etc/secuboot/config.sh

HOSTNAME="$1"
if [ -z "$HOSTNAME" ]; then
	echo "usage: $0 hostname"
	exit 1
fi

tar -C / -czf "$HOSTNAME".apkovl.tar.gz \
	--numeric-owner --owner=0 --group=0 \
	etc/secuboot