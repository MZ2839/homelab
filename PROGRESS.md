# Progress

Tick an item only after its test has been run and the output seen.

## Decisions
- Plan approved 2026-12-23. Mode: FAST.
- Repo is public at github.com/MZ2839/homelab (first pushed 2026-12-26). One commit per finished piece of work. Nothing is pushed without asking.
- Password manager: Apple Passwords.
- Tailscale: free Personal plan, account created in stage 3. Remote test from an iPhone on mobile data.
- AWS (decided 2026-12-28): traditional ("advanced") sign-up on the Free plan, with a card. Region Sydney (ap-southeast-2). US$5 monthly budget alert, which only warns and doesn't stop spending. Estimated cost about US$0.25 a year.
- DECIDE BY END OF MAY 2027: the AWS Free plan ends 6 months after sign-up, then the account closes and its data is deleted 90 days later. Upgrade to pay-as-you-go, or let it close.
- Don't turn on AWS Organizations or Control Tower: that moves the account off the Free plan.
- Alerts: private Discord channel (set up by the owner 2026-12-30).
- Backups: restic to S3, daily at 20:00, kept 14 days (confirmed 2026-12-28).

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
- [x] Costs explained and agreed (2026-12-28, prices from AWS's public price list)
- [x] restic 0.18.1 installed in the VM from Ubuntu's own packages
- [x] Backup job written (config/backup) and tested with a throwaway repository inside the VM (2026-12-29: 130 restored files matched their checksums, both databases passed their integrity check, restored Git repo was at the same commit as the Mac)
- [x] Backup failures tested (2026-12-29: a failed copy and a missing repository both gave a failed service, the apps restarted and no copy of the data was left behind)
- [x] AWS account opened on the Free plan by the owner (2026-12-29, the billing page says "Your free plan account does not get charged")
- [x] MFA on root (passkey), no root access keys (2026-12-29, seen on the Security credentials page)
- [x] US$5 budget alert set (budget `homelab-monthly` seen in the list 2026-12-29; email address verified 2026-12-30, confirmed by the owner; the verification email had gone to Spam)
- [x] Private S3 bucket in Sydney (2026-12-29: Block all public access is on, and a request without a login got a 403; its name contains the AWS account number, so keep the name out of this repo)
- [x] IAM user that can only use that bucket (2026-12-29: its key could list the bucket, and AWS refused it the list of all buckets, the bucket's policy and the account's users)
- [x] restic password made on the server and saved in the password manager (confirmed by the owner)
- [x] First backup to S3 (2026-12-29, 132 files, 24 seconds, about 640 KB stored), then the 20:00 timer turned on
- [x] DONE WHEN: timer has run, restored data matches, restore time recorded (2026-12-29: timer tested by setting it a few seconds ahead; 131 files matched their checksums in 20 seconds, and a second Gitea was running from the restored files after 32 seconds)
- [x] Backup run by hand with monitoring on (2026-12-30: 143 files, 55 seconds, repository check found no errors). The Mac was short of memory, so n8n took about 4 minutes to start again and an "n8n has not answered" alert was sent.
- [x] First run at the real time of 20:00 checked (2026-12-30: started 20:00:08, finished 20:00:59, 142 files, repository check found no errors, next run set for 20:00 the next day). n8n was back at 20:03:30 and no alert was sent
- [ ] Slow spell after that run looked at again once the Mac has been restarted: from 20:04 to 20:12 n8n, Gitea and the server metrics missed some checks (n8n for just over 3 minutes at one point), then it settled by itself. The server had 1.3 GB of memory free and the Mac was using 6.4 of its 7.2 GB of swap, so the Mac is the likely cause. The "has not answered" alert stays at 3 minutes for now
- [ ] Interview questions and break-and-fix exercise done by the owner (put off by the owner on 2026-12-29, doesn't hold up stage 7; both are in the private interview notes)
- [x] Resume bullet: "Automated daily encrypted backups from a virtualised Ubuntu home lab to AWS S3 using restic and systemd, with a least-privilege IAM user, and verified a restore of 131 files by checksum in 20 seconds."

## Stage 7: Prometheus and Grafana
- [x] Node exporter 1.10.2 installed from Ubuntu's packages, Prometheus 3.17.0 running, all 4 sources reporting (2026-12-29: server, Gitea, n8n and Prometheus itself)
- [x] Grafana 13.4.1 running with a dashboard and 5 alert rules, all set up from files, reachable only through the SSH tunnel (http://localhost:3001)
- [x] Alerts tested with a stand-in receiver on the server (2026-12-29: stopping Gitea and blocking the backup script each sent a problem alert, and a fixed alert after they were put right)
- [x] Grafana restarts by itself when the clock jumps (2026-12-30: after a night asleep it was replaying every missed check, which would have taken over an hour; fixed with config/grafana-clock and tested with two 2-minute clock jumps)
- [x] Alert rules changed so that missing data keeps the last state, because a gap had caused a false alert (2026-12-30: stopping the node exporter and stopping Prometheus still sent alerts, docs/troubleshooting.md no. 9)
- [ ] Grafana and alerts checked after a real night asleep
- [ ] Grafana password saved in the password manager by the owner
- [x] Discord webhook made by the owner and saved on the server (2026-12-30, file readable by labadmin only)
- [x] DONE WHEN: a stopped service triggers an alert, and it clears after the fix (2026-12-30, seen in Discord: Gitea and Tailscale stopped at 17:49, both alerts sent by 17:52, both cleared a minute after restarting; Prometheus tested the same way)
- [ ] Disk and memory alerts not triggered in a test (their numbers are read correctly)
- [ ] Interview questions and break-and-fix exercise done by the owner (both are in the private interview notes, don't hold up stage 8)
- [x] Resume bullet: "Set up Prometheus and Grafana monitoring on a virtualised Ubuntu home lab with alerts to Discord, and verified that stopped services were reported within 4 minutes and cleared after recovery."

## Stage 8: Ansible rebuild
- [x] Ansible 14.7.0 (core 2.21.7) installed on the Mac in .venv, version fixed in ansible/requirements.txt
- [x] Ubuntu 26.04.1 installer found on the Mac, checksum matches Ubuntu's (it had moved to another folder in Downloads)
- [x] Ansible files written for stages 2 to 7 and dry-run against the current server (2026-12-30: no differences in the base, Docker and Tailscale parts; elsewhere only the new and updated backup scripts and stricter file permissions)
- [x] Restore script for a new, empty server written (config/backup/homelab-restore.sh; it refused to run on the live server, a real restore with it is not tested yet)
- [ ] New VM created and Ubuntu installed by the owner (current VM shut down first, nothing deleted)
- [ ] Ansible run on the new VM, backup restored, time recorded
- [ ] Second run reports no changes
- [ ] Earlier tests repeated on the new VM
- [ ] DONE WHEN: all earlier tests pass on a new VM, a second run reports no changes, rebuild time recorded

## Close-out
- [ ] Passwordless sudo removed and proven gone
- [ ] labadmin removed from the `lxd` group (Ubuntu adds it by default, and it can be used to become root)
- [ ] README.md and docs/ finished
