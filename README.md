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
| 6. Backups to AWS S3 | Next |
| 7. Monitoring with Prometheus and Grafana | Planned |
| 8. Full rebuild with Ansible | Planned |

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

Both apps only listen inside the server. I open them in my Mac's browser through an SSH tunnel:

```bash
ssh -N -L 3000:127.0.0.1:3000 -L 5678:127.0.0.1:5678 homelab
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
