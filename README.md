# Virtualised home lab

A small Linux server that I'm building in stages to learn cloud engineering: secure access, containers, backups, monitoring and automation. It runs as a virtual machine on my Mac. It's a learning project, not a production or 24/7 server.

## Setup

| Part | Choice |
|---|---|
| Host | Apple Silicon Mac (M1, 8 GB RAM) |
| Virtualisation | UTM, using Apple's ARM64 virtualisation rather than emulation |
| Server | Ubuntu Server 26.04 LTS (ARM64), 2 cores, 3 GB RAM, 30 GB disk |

## Progress

| Stage | Status |
|---|---|
| 1. Ubuntu VM and SSH | Done |
| 2. SSH keys and firewall | Done |
| 3. Remote access with Tailscale | Done |
| 4. Docker and Compose | Done |
| 5. Gitea and n8n | Done |
| 6. Backups to AWS S3 | Working, final checks left |
| 7. Monitoring with Prometheus and Grafana | Working, final checks left |
| 8. Full rebuild with Ansible | In progress |

[PROGRESS.md](PROGRESS.md) lists each step. A step is only ticked after its test has been run.

## Security so far

- SSH accepts keys only. Password and root login are off.
- The firewall blocks all incoming connections except SSH. Devices on my private Tailscale network are the exception: Tailscale puts its own allow rule ahead of the firewall, so they can reach any port.
- Secrets are never committed.

**How it was tested:** logging in without the key and logging in as root were both refused, before and after a restart. A test service on port 8099 could be reached from the Mac before the firewall was on, and not after.

## Remote access

I can reach the server from outside my home through Tailscale, a private encrypted network between my own devices. No ports are opened on my router.

**How it was tested:** I logged in over SSH from my iPhone on mobile data with Wi-Fi off, and the login appeared in the server's log. Tailscale also reconnected by itself after a restart. The phone has its own SSH key, which only works from the phone's Tailscale address. The server is only reachable while my Mac is awake.

## Containers

Docker and Compose are installed from Docker's official package source. [compose/test-web](compose/test-web/compose.yaml) is a small web server that I used to test the setup.

- **Ports are published on 127.0.0.1 only,** because Docker can open ports past the ufw firewall.
- **Image versions are fixed,** so a rebuild uses the same version of each image.
- **Logs are limited** to three 10 MB files per container ([daemon.json](config/docker/daemon.json)), so they can't fill the disk.
- **Docker needs `sudo`.** Being in the `docker` group is as good as being root, so my user isn't in it.

**How it was tested:** the test page loaded inside the server, but not from the Mac or on the server's Tailscale address. After a restart, Docker and the container started by themselves.

## Apps

| App | What it does | Setup |
|---|---|---|
| Gitea 28.5.0 | Private Git server that holds a copy of this repo | [compose/gitea](compose/gitea/compose.yaml) |
| n8n 3.7.6 | Automation. A small [workflow](compose/n8n/workflows/latest-commit.json) fetches the latest commit from GitHub | [compose/n8n](compose/n8n/compose.yaml) |

Both apps only listen inside the server. I open them, and Grafana, in my Mac's browser through an SSH tunnel:

```bash
ssh -N -L 3000:127.0.0.1:3000 -L 5678:127.0.0.1:5678 -L 3001:127.0.0.1:3001 homelab
```

I left out n8n's optional AI assistant, because it needs a privileged container and more memory than this server has.

**How it was tested:** I pushed this repo to Gitea, and a fresh copy matched commit for commit. The n8n workflow ran successfully. After a restart, both apps had exactly the same data as before.

**Before the first start,** each app needs its own secret, which stays on the server:

```bash
# In the gitea folder
mkdir -p data config && install -d -m 700 secrets
(umask 077; openssl rand -hex 32 | tr -d '\n' > secrets/secret_key)

# In the n8n folder
mkdir -p data
(umask 077; echo "N8N_ENCRYPTION_KEY=$(openssl rand -hex 32)" > .env)
```

Then run `sudo docker compose up -d` in each folder. The data folders must belong to user ID 1000.

## Backups

Every day at 20:00 the server makes an encrypted backup of both apps with [restic](https://restic.net) and sends it to a private AWS S3 bucket in Sydney. Backups are kept for 14 days. The files are in [config/backup](config/backup).

- **The apps stop briefly while their files are copied,** so the databases can't change halfway through. The upload uses the copy, so a slow connection doesn't keep the apps down.
- **Everything is encrypted before it leaves the server.** The password is also in my password manager, because the backups can't be opened without it.
- **The server's AWS key only works on this one bucket** ([policy](config/backup/iam-policy.json)). The account's root user has MFA and no access keys.
- **A missed backup runs later.** If the server was off or asleep at 20:00, it runs once the server is back.

**How it was tested:** I restored a backup from S3 into a separate folder. All 131 files matched their checksums in 20 seconds, and a second copy of Gitea was running from them after 32 seconds, on a server that already had Docker. I also made the backup fail in two ways, and both times the apps started again and the failure was reported.

To set it up, create the bucket and an IAM user with the policy above, then run this on the server:

```bash
sudo apt install restic
sudo install -m 755 config/backup/homelab-backup.sh /usr/local/sbin/homelab-backup
sudo install -m 755 config/backup/homelab-backup-setup.sh /usr/local/sbin/homelab-backup-setup
sudo install -m 644 config/backup/homelab-backup.service config/backup/homelab-backup.timer /etc/systemd/system/
sudo homelab-backup-setup BUCKET_NAME   # asks for the AWS key
sudo sh -c 'set -a; . /etc/homelab-backup/env; restic init'
sudo systemctl daemon-reload && sudo systemctl enable --now homelab-backup.timer
```

To restore the newest backup into a separate folder and check it, without touching the live data:

```bash
sudo sh -c 'set -a; . /etc/homelab-backup/env; restic restore latest --tag homelab --target /var/tmp/restore'
sudo sh -c 'cd /var/tmp/restore/var/lib/homelab-backup/copy && sha256sum -c --quiet SHA256SUMS && echo OK'
```

## Monitoring

Prometheus collects numbers from the server, Gitea, n8n and itself every 15 seconds. Grafana shows them on a dashboard and sends alerts. The files are in [compose/monitoring](compose/monitoring).

| Alert | Sent when |
|---|---|
| App or server metrics down | An app, the server's metrics or Prometheus hasn't answered for 3 minutes |
| Server service stopped | Docker, SSH or Tailscale has been stopped for 2 minutes |
| Backup failed | The last backup ended with an error |
| Disk almost full | More than 80% used for 5 minutes |
| Memory almost full | More than 90% used for 5 minutes |

- **The dashboard and alert rules are files in this repo,** so a rebuild gets the same ones without any clicking.
- **Nothing is open to the network.** Prometheus, Grafana and the node exporter only listen inside the server.
- **Grafana restarts when the clock jumps.** The server's clock stops while my Mac sleeps, and Grafana would otherwise run every check it missed before looking at the present ([config/grafana-clock](config/grafana-clock)).
- **It can't report its own outage.** Monitoring runs on the server it watches, so if the whole server or Docker stops, no alert is sent.

**How it was tested:** I stopped Gitea, Tailscale and Prometheus. Each one sent a problem alert to my private Discord channel within 4 minutes, and a fixed alert within 2 minutes of being started again. The backup alert was tested the same way with a stand-in receiver on the server. The disk and memory alerts haven't been triggered yet.

To set it up on the server:

```bash
sudo install -m 644 config/node-exporter/prometheus-node-exporter /etc/default/prometheus-node-exporter
sudo apt install --no-install-recommends prometheus-node-exporter   # keep the existing settings file if asked

# In the monitoring folder. Grafana runs as user 472, so it must own the password file.
install -d -m 700 secrets
(umask 077; openssl rand -hex 16 | tr -d '\n' > secrets/grafana_admin_password)
sudo chown 472 secrets/grafana_admin_password && sudo chmod 400 secrets/grafana_admin_password
./setup-discord.sh   # asks for the Discord webhook address
sudo docker compose up -d

# From the top folder of this repo: restart Grafana after clock jumps
sudo install -m 644 config/grafana-clock/grafana-clock-change.* /etc/systemd/system/
sudo systemctl daemon-reload && sudo systemctl enable --now grafana-clock-change.timer
```

## Apply the same settings

Run these on the server, from a copy of this repo. Set up key login first, and keep a second way in (such as the VM's console), because a mistake here can lock you out.

```bash
# SSH: keys only, no root login
sudo install -m 644 config/ssh/00-homelab.conf /etc/ssh/sshd_config.d/
sudo sshd -t && sudo systemctl reload ssh

# Firewall: allow SSH before turning it on
sudo ufw default deny incoming
sudo ufw allow 22/tcp comment SSH
sudo ufw enable

# Clock: correct large gaps after the host has been asleep
sudo install -m 644 config/chrony/homelab-makestep.conf /etc/chrony/conf.d/
sudo systemctl restart chrony
```

To add Tailscale on Ubuntu 26.04 from its official package source:

```bash
curl -fsSL https://pkgs.tailscale.com/stable/ubuntu/resolute.noarmor.gpg | sudo tee /usr/share/keyrings/tailscale-archive-keyring.gpg >/dev/null
curl -fsSL https://pkgs.tailscale.com/stable/ubuntu/resolute.tailscale-keyring.list | sudo tee /etc/apt/sources.list.d/tailscale.list
sudo apt update && sudo apt install tailscale
sudo tailscale up
```

## Problems solved

[docs/troubleshooting.md](docs/troubleshooting.md) records what broke, how I found the cause and how it was fixed. One example is the server's clock falling two days behind because it stops while the Mac sleeps.
