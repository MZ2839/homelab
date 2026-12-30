#!/usr/bin/env bash
# Saves the Discord webhook address in .env next to this script. Run it on the server.
# Anyone with the address can post in the channel, so it is typed in here and never committed.
set -euo pipefail
umask 077

read -rsp "Discord webhook URL (nothing shows while you paste): " url; echo
[[ $url =~ ^https://discord(app)?\.com/api/webhooks/[0-9]+/[A-Za-z0-9_-]+$ ]] || { echo "That doesn't look like a Discord webhook URL. Nothing was saved." >&2; exit 1; }

cd "$(dirname "$0")"
echo "DISCORD_WEBHOOK_URL=$url" > .env.new
mv .env.new .env
echo "Saved to $PWD/.env, readable by this user only."
