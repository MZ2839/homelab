#!/usr/bin/env bash
# Backs up the apps' data and settings to an encrypted restic repository.
# Run as root by homelab-backup.service, which supplies the repository settings.
set -euo pipefail

source_dir=/home/labadmin/homelab
copy_dir=${STATE_DIRECTORY:?run this through homelab-backup.service}/copy
apps=(gitea n8n)
stopped=()

compose() { docker compose -f "$source_dir/$1/compose.yaml" "${@:2}"; }

start_apps() {
  for app in "${stopped[@]}"; do compose "$app" start; done
  stopped=()
}

# Whatever happens, start the apps again and delete the copy, because it contains secrets.
trap 'start_apps; rm -rf "$copy_dir"' EXIT

# Stop the apps so their databases aren't changing, copy the files, then start them again.
# Uploading from the copy means a slow connection doesn't keep the apps down.
rm -rf "$copy_dir"
for app in "${apps[@]}"; do
  if [ -n "$(compose "$app" ps --quiet --status running)" ]; then
    stopped+=("$app")
    compose "$app" stop
  fi
done
cp -a "$source_dir" "$copy_dir"
start_apps

# Save a checksum of every file inside the backup, so a restore can be checked later.
(cd "$copy_dir" && find . -type f ! -name SHA256SUMS -print0 | sort -z | xargs -0 sha256sum > SHA256SUMS)

restic backup --tag homelab "$copy_dir"

# Keep every backup from the 14 days before the newest one, delete older ones, then check the repository.
restic forget --tag homelab --keep-within 14d --prune
restic check
