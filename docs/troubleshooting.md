# Troubleshooting

## 1. VM kept opening the Ubuntu installer after the install (stage 1)

- **Symptom:** after the install, the VM showed the GRUB menu with "Try or Install Ubuntu Server" instead of a login prompt.
- **Cause:** the installer ISO was still attached as a virtual CD/DVD, and the VM started from it before its own disk.
- **How we confirmed it:** UTM's drive list still showed the ISO. The VM's network name was `ubuntu-server` (the installer's), not `homelab`. The virtual disk held about 7.5 GB, so Ubuntu had been written to it.
- **Fix:** powered the VM off at the installer, removed the CD/DVD drive from the VM's settings and started it again. The main disk was not changed.
- **Result:** the VM started from its own disk and appeared on the network as `homelab`.
- **To undo:** add a removable drive in UTM's settings for the VM and choose the ISO.

## 2. VM clock was two days behind (stage 2)

- **Symptom:** the VM said 24 December when the real date was 26 December. `timedatectl` showed `System clock synchronized: no`, although the time service was running.
- **Cause:** the VM freezes when the Mac sleeps, and its clock stops too. Ubuntu's time service (chrony) is set to `makestep 1 3`, so it only makes big jumps in its first 3 updates after starting. After that it corrects very slowly, which would take weeks for a two-day gap.
- **How we confirmed it:** the chrony log said `System clock wrong by 143602.494109 seconds`, and `chronyc tracking` showed the clock about 162,000 seconds slow.
- **Fix:** added `/etc/chrony/conf.d/homelab-makestep.conf` containing `makestep 1 -1`, which allows a jump at any time if the clock is more than 1 second out. Then restarted chrony.
- **Result:** `synchronized: yes`, and five time servers agreed with the VM to within 0.1 seconds. Later the same day the Mac slept twice, and chrony corrected the gaps by itself (`System clock was stepped by 883.277683 seconds`, then 591 seconds).
- **Seen again (stage 6):** after a night asleep the clock was 68,142 seconds (about 19 hours) behind. Chrony corrected it by itself about five minutes after the Mac woke. Three daily timers that were due overnight ran at that same moment, so a missed timer catches up once the clock is right.
- **To undo:** delete that file and run `sudo systemctl restart chrony`.
- **Also found:** the VM looked a few seconds behind the Mac, but `sntp time.apple.com` showed the Mac was 7.7 seconds fast.

## 3. Tailscale sign-in failed while the Mac was asleep (stage 3)

- **Symptom:** the server stayed on `NeedsLogin`, with `register request: ... read: connection timed out`.
- **Cause:** the Mac went to sleep while the sign-in was waiting. The VM froze, and its connection to Tailscale dropped.
- **How we confirmed it:** the Tailscale log said `time jump detected (slept 14m58s), probably wake from sleep`. The VM could reach Tailscale's servers normally when tested afterwards.
- **Fix:** kept the Mac awake with `caffeinate -i` and started the sign-in again.
- **Lesson:** the server is only available while the Mac is awake, so this is not a 24/7 server.

## 4. iPhone could not connect over SSH (stage 3)

- **Symptom:** Apple's Shortcuts app said `Run Script Over SSH could not connect to the SSH server`. The server's SSH log showed no attempt at all.
- **What we found on the server:** the VM had just woken from a two-day sleep, and Tailscale reported `Unable to connect to the Tailscale coordination server`. Restarting it (`sudo systemctl restart tailscaled`) cleared that error, but Shortcuts still failed.
- **How we narrowed it down:** `tailscale ping --tsmp` showed the encrypted tunnel to the phone worked. A temporary test page, reachable only over Tailscale, opened in the phone's browser. So the network was fine and only the Shortcuts app was failing. Its mobile data switch was already on.
- **Fix:** used a different SSH app (a-Shell mini) with its own key. The login worked over mobile data.
- **Not solved:** why Shortcuts could not connect. Also not tested: whether Tailscale would have recovered by itself after the long sleep.
- **Lesson:** check whether the traffic reaches the server before changing keys or settings.

## 5. First push to Gitea failed (stage 5)

- **Symptom:** `error: Unable to access repository path` on the first `git push`, although Gitea accepted the SSH key.
- **What we found:** the repo didn't exist yet, and Gitea was set to create it on the first push. It did create an empty repo with the right permissions, but that first push still failed.
- **Fix:** pushed again. The second push worked, and a fresh copy matched the original commit for commit.
- **Not solved:** why the first push failed. It only happened once, so creating the repo in the web page first may avoid it.

## 6. VM took over four minutes to restart (stage 5)

- **Symptom:** restarts normally took about 36 seconds. This one took over four minutes, and SSH kept timing out.
- **Cause:** the Mac was overloaded, so the VM got very little processor time. macOS showed a memory warning, 3.6 GB of swap in use and a load of about 16 while Spotlight was indexing files.
- **How we confirmed it:** the VM's log showed services timing out during shutdown, but no crash. Inside the VM, no swap was in use and about 2 GB of memory was free, so the VM itself wasn't short of memory.
- **Fix:** waited for it to finish starting. Both apps' data was identical to before the restart.
- **Lesson:** when a VM is slow, check the host as well as the VM. With 8 GB of memory, it helps to close other apps on the Mac first.

## 7. n8n was "healthy" but its page gave a 404 (stage 5)

- **Symptom:** just after the n8n container was recreated, Docker showed it as healthy, but opening the page from the Mac first timed out and then gave a 404.
- **Likely cause:** n8n answers its health check before its web page is ready. The Mac was also busy (3.4 GB of swap in use), which slowed the start.
- **How we checked:** the same request gave a 200 a little later with no changes made, and the container hadn't restarted or run out of memory.
- **Fix:** none needed, only waiting.
- **Lesson:** "healthy" only means the health check passed. Test the real page too.

## 8. A database check left an empty file in Gitea's data folder (stage 6)

- **Symptom:** a script comparing the restored databases with the live ones stopped with `no such table: repository`.
- **Cause:** the script opened the live database as `gitea.db?mode=ro` without telling SQLite that this was a URI. SQLite took the whole text as a file name and created a new, empty database with that name.
- **How we confirmed it:** the folder held a 0-byte file called `gitea.db?mode=ro`, made at the time of the check. The real `gitea.db` had not changed.
- **Fix:** deleted the empty file and ran the check again with `uri=True`, which opens the database read-only. The restored and live databases matched.
- **Lesson:** SQLite creates a file that doesn't exist instead of giving an error, so open live databases read-only.

## 9. Grafana checked last night instead of now (stage 7)

- **Symptom:** after a night asleep, Grafana showed "App or server metrics down" as firing, although all four sources were up. Its page then stopped answering, and the server's load went above 14 on 2 cores.
- **Cause:** the VM's clock stops while the Mac sleeps, then jumps forward (see no. 2). Grafana didn't skip the checks it had missed. It ran them all in order, using last night's times, when there was no data.
- **How we confirmed it:** the log said `Tick dropped because alert rule evaluation is too slow` with times from the evening before. In the first 3 minutes it got through about 51 minutes of a 19-hour gap, so catching up would have taken over an hour. A real problem in that time would have been missed. After a restart, the log showed `first_tick` at the current time and all five rules went back to normal.
- **Fix:** a systemd timer with `OnClockChange=true` ([config/grafana-clock](../config/grafana-clock)) restarts Grafana whenever the clock jumps.
- **Result:** moving the clock back 2 minutes and then forward again restarted Grafana both times.
- **Also found:** the test sent one false alert, saying Docker, SSH and Tailscale were stopped. Prometheus showed them running at every reading it took. It had no readings from the time asleep, and the alert rules treat "no data" as a problem. The message went out when the test moved the clock back. The real jump forward that afternoon sent nothing.
- **Fix for the false alert:** missing data now keeps the last state (`noDataState: KeepLast`). Real failures still send alerts: the node exporter and Prometheus were each stopped, and both sent a problem alert and then a fixed one.
- **Found while testing that:** with Prometheus stopped, the alert said "The backup failed", because every rule reported the error in its own words. Now only the "App or server metrics down" rule reports it.
- **Still to check:** all of this after a real night asleep.
- **To undo:** `sudo systemctl disable --now grafana-clock-change.timer`
