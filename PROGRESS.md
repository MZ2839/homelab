# Progress

Tick an item only after its test has been run and the output seen.

## Decisions
- Plan approved 2026-12-23. Mode: FAST.
- Repo is public at github.com/MZ2839/homelab (first pushed 2026-12-26). One commit per finished piece of work. Nothing is pushed without asking.
- Password manager: Apple Passwords.
- Tailscale: free Personal plan, account created in stage 3. Remote test from an iPhone on mobile data.
- AWS: Free plan, account opened at stage 6 and not earlier (it closes after 6 months or when credits run out). Check whether sign-up needs a card. Region and US$5 alert still to be confirmed.
- Alerts: private Discord channel (default, confirm in stage 7).
- Backups: daily at 20:00, kept 14 days (default, confirm in stage 6).

## Stage 0: Setup
- [x] Read-only checks on the Mac
- [x] CLAUDE.md, PROGRESS.md and .gitignore written
- [x] Apple Command Line Tools installed, `git` works
- [x] Git repo created in this folder
- [x] UTM 5.0.9-2 downloaded to ~/Downloads/homelab-installers, checksum verified
- [x] Ubuntu 26.04.1 ISO downloaded to the same folder, checksum verified

## Stage 1: Ubuntu VM and SSH
- [x] UTM 5.0.9 installed, Gatekeeper check passed
- [x] VM created (3 GB RAM, 2 cores, 30 GB disk, no LVM) and Ubuntu installed
- [x] OpenSSH running (answers on 192.168.64.2)
- [x] `homelab` SSH alias on the Mac (~/.ssh/config, 192.168.64.2), login tested
- [x] DONE WHEN: `ssh homelab` works, and still works after a VM reboot (2026-12-24: logged in before the reboot, and again after it with uptime 1 min)
- [x] Secret scan clean, first commit approved (local only; placeholder email, change it before publishing)
- [x] Resume bullet: "Built a virtualised home lab running Ubuntu Server 26.04 LTS (ARM64) on Apple Silicon with UTM, with SSH access verified after a reboot."

## Stage 2: SSH keys and firewall
- [x] `homelab` alias set to use a dedicated key, ~/.ssh/id_ed25519_homelab (checked with `ssh -G`; old config saved as ~/.ssh/config.bak-stage2)
- [x] ed25519 key created with a passphrase, key login works (2026-12-26, tested with passwords disabled on the client)
- [x] Temporary passwordless sudo on (/etc/sudoers.d/90-homelab-build), moved here from stage 1 because it is only useful once Claude can log in with the key (REMOVE AT END OF PROJECT)
- [x] Time zone set to Australia/Sydney
- [x] VM clock was two days behind after the Mac slept, fixed (docs/troubleshooting.md no. 2)
- [x] 59 pending updates installed (2026-12-26, 0 left, VM restarted, no failed services, key login still works)
- [x] Firewall (ufw) on, allowing SSH only (test port 8099 was reachable from the Mac before, blocked after)
- [x] DONE WHEN: key login works, password login is refused, root login is off (2026-12-26, tested before and after a VM restart; settings in /etc/ssh/sshd_config.d/00-homelab.conf)
- [x] VM clock corrects itself after the Mac sleeps (2026-12-26, gaps of 883 and 591 seconds fixed automatically)
- [x] Secret scan clean, commit approved (local only)
- [x] Resume bullet: "Hardened SSH on a virtualised Ubuntu Server home lab with passphrase-protected ed25519 keys, password and root login disabled, and a default-deny firewall, verified with refused-login and blocked-port tests."

## Stage 3: Tailscale
- [x] Tailscale 1.106.6 installed in the VM from the official apt repository, service starts at boot
- [x] VM signed in to the owner's Tailscale account (2026-12-26)
- [x] Tailscale app on the iPhone, signed in to the same account, online
- [x] iPhone has its own SSH key on the server, limited to the iPhone's Tailscale address (made in a-Shell mini; Apple's Shortcuts app never managed to connect, cause not found)
- [x] Key expiry turned off for the server only, so it isn't signed out after 180 days (checked: never expires)
- [x] DONE WHEN: SSH over Tailscale works from another network, with no router ports opened (2026-12-28, iPhone on mobile data with Wi-Fi off, login seen in the server's log)
- [x] Tailscale reconnects by itself after a VM restart (2026-12-28)
- [x] Resume bullet: "Set up private remote access to a virtualised Ubuntu home lab with Tailscale, and verified SSH from a phone on mobile data with no router ports opened."

## Stage 4: Docker and Compose
- [x] Docker 29.10.2 and Compose 5.8.1 installed from Docker's official apt repository, signing key checked
- [x] Container logs limited to 3 files of 10 MB each (config/docker/daemon.json)
- [x] Test web container published on 127.0.0.1 only: works inside the VM, not reachable from the Mac or on the VM's Tailscale address
- [x] DONE WHEN: a test container runs, and Docker starts after a reboot (2026-12-28, the container also started by itself)
- [x] Decided: Docker is run with sudo, labadmin is not in the docker group
- [x] Resume bullet: "Deployed Docker and Compose on an ARM64 Ubuntu home lab with log limits, health checks and localhost-only ports, and verified containers restart after a reboot."

## Stage 5: Gitea, then n8n
- [x] Gitea 28.5.0 running, sign-ups off, reachable only through an SSH tunnel (`ssh -N homelab-apps`)
- [x] This repo pushed to Gitea as a private repo, fresh copy matched the Mac exactly
- [x] Gitea finished and tested before n8n starts (2026-12-28, account, key and repo survived a VM restart)
- [x] n8n 3.7.6 running, reachable only through the same tunnel, without the optional AI assistant (it needs a privileged container and 4 GB of memory)
- [x] n8n encryption key saved in the password manager (confirmed by the owner)
- [x] DONE WHEN: repo pushed to Gitea, n8n workflow run, both keep data after a reboot (2026-12-28, data identical before and after)
- [x] n8n tested again after a port fault was set up on purpose and put right (2026-12-28, page loads from the Mac, data unchanged)
- [ ] Break-and-fix exercise done by the owner (put off by the owner on 2026-12-28, doesn't hold up stage 6; steps are in the private interview notes)
- [x] Resume bullet: "Self-hosted Gitea and n8n with Docker Compose on a virtualised ARM64 home lab, reachable only through an SSH tunnel, and verified that data was unchanged after a reboot."

## Stage 6: Backups to AWS S3
- [ ] Costs explained, MFA on root, budget alert set
- [ ] DONE WHEN: timer has run, restored data matches, restore time recorded

## Stage 7: Prometheus and Grafana
- [ ] DONE WHEN: a stopped service triggers an alert, and it clears after the fix

## Stage 8: Ansible rebuild
- [ ] DONE WHEN: all earlier tests pass on a new VM, a second run reports no changes, rebuild time recorded

## Close-out
- [ ] Passwordless sudo removed and proven gone
- [ ] labadmin removed from the `lxd` group (Ubuntu adds it by default, and it can be used to become root)
- [ ] README.md and docs/ finished
