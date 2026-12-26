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
- **Result:** `synchronized: yes`, and five time servers agreed with the VM to within 0.1 seconds. Not yet tested: whether it corrects itself after the next Mac sleep.
- **To undo:** delete that file and run `sudo systemctl restart chrony`.
- **Also found:** the VM looked a few seconds behind the Mac, but `sntp time.apple.com` showed the Mac was 7.7 seconds fast.
