#!/usr/bin/env bash
# Puts the newest backup in place on a new, empty server. Run as root, before the apps are first started.
# It refuses to run if there is any app data, so it can't replace live data.
set -euo pipefail
umask 077

target=/home/labadmin/homelab
[ ! -e "$target" ] || { echo "$target already exists. Nothing was changed." >&2; exit 1; }

work=$(mktemp -d /var/tmp/homelab-restore.XXXXXX)
trap 'rm -rf "$work"' EXIT

set -a; . /etc/homelab-backup/env; set +a
restic restore latest --tag homelab --target "$work"

# Only use the files if every one matches the checksum saved with the backup.
copy=$work/var/lib/homelab-backup/copy
(cd "$copy" && sha256sum -c --quiet SHA256SUMS)
echo "All $(wc -l < "$copy/SHA256SUMS") files match their checksums."
rm "$copy/SHA256SUMS"
mv "$copy" "$target"
echo "Restored to $target."
