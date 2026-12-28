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
