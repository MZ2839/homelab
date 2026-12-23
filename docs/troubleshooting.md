# Troubleshooting

## 1. VM kept opening the Ubuntu installer after the install (stage 1)

- **Symptom:** after the install, the VM showed the GRUB menu with "Try or Install Ubuntu Server" instead of a login prompt.
- **Cause:** the installer ISO was still attached as a virtual CD/DVD, and the VM started from it before its own disk.
- **How we confirmed it:** UTM's drive list still showed the ISO. The VM's network name was `ubuntu-server` (the installer's), not `homelab`. The virtual disk held about 7.5 GB, so Ubuntu had been written to it.
- **Fix:** powered the VM off at the installer, removed the CD/DVD drive from the VM's settings and started it again. The main disk was not changed.
- **Result:** the VM started from its own disk and appeared on the network as `homelab`.
- **To undo:** add a removable drive in UTM's settings for the VM and choose the ISO.
