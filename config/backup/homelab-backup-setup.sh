#!/usr/bin/env bash
# Saves the backup settings on the server. Run as root: homelab-backup-setup BUCKET_NAME
# It asks for the AWS key instead of taking it as an argument, so the key stays out of shell history and logs.
set -euo pipefail
umask 077

bucket=${1:?usage: homelab-backup-setup BUCKET_NAME}
dir=/etc/homelab-backup

read -rp "Access key ID: " key_id
read -rsp "Secret access key (nothing shows while you paste): " secret; echo

[[ $key_id =~ ^AKIA[A-Z0-9]{16}$ ]] || { echo "That doesn't look like an access key ID. Nothing was saved." >&2; exit 1; }
[[ $secret =~ ^[A-Za-z0-9/+=]{40}$ ]] || { echo "That doesn't look like a secret access key. Nothing was saved." >&2; exit 1; }

install -d -m 700 "$dir"

# Never replace an existing restic password: older backups can't be opened without it.
if [ ! -e "$dir/restic-password" ]; then
  openssl rand -hex 32 > "$dir/restic-password"
  echo "Made a new restic password. Save it in your password manager."
fi

cat > "$dir/env.new" <<SETTINGS
RESTIC_REPOSITORY=s3:s3.ap-southeast-2.amazonaws.com/$bucket
RESTIC_PASSWORD_FILE=$dir/restic-password
AWS_ACCESS_KEY_ID=$key_id
AWS_SECRET_ACCESS_KEY=$secret
SETTINGS
mv "$dir/env.new" "$dir/env"
echo "Saved to $dir/env, readable by root only."
