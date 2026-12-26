# Resizable BAR on an AMD FX (no BIOS support needed)

*[Versão em português](rebar.pt-BR.md)*

> **Using the FX Void image?** This is already on. This page is for other distributions, or to learn how it works.

Resizable BAR working on a 2012 FX-6300 with an RX 580, on Linux, without a BIOS mod. It takes one kernel parameter:

```
pci=big_root_window
```

**Test machine:** FX-6300 @ 4.2 GHz, ASUS M5A78L-M/USB3, RX 580 2048SP 8 GB, Void Linux, Mesa 26.3.1.

## Which CPUs it works on

**AMD Family 15h only.** The kernel applies this fix to these models and no others:

| CPU | Works? |
|---|---|
| FX (Bulldozer and Piledriver) | Yes |
| Trinity and Richland APUs | Yes |
| Kaveri, Carrizo and Stoney Ridge APUs | Yes |
| Phenom II and Athlon II (Family 10h) | **No** |
| Ryzen | Not needed: use the "Resizable BAR" option in the BIOS |
| Intel (any) | **No** |

"Yes" means the kernel covers that model, not that I tested it. The only machine tested here is the one above.

To check yours, the family has to be **21** (that's 15h in decimal):

```
$ lscpu | grep -i "cpu family"
CPU family:               21
```

Your graphics card also has to support a larger BAR. See [Check that it worked](#check-that-it-worked).

## Before you try it

- **It's a hack.** The kernel docs call the window "slightly risky", because it may conflict with devices the BIOS didn't report. It also taints the kernel.
- **I've only been using it since December 23, 2026**, so there is no long-term stability record yet.
- **The gain depends on the game.** Red Dead Redemption 2 doubled because it was choking on the 256 MB window. Other games may gain nothing, or even get slower.

## How to try it

**Test it for a single boot first:**

1. In the GRUB menu, press `e`.
2. Add `pci=big_root_window` to the end of the line that starts with `linux`.
3. Press `Ctrl+X` to boot.

If it hangs, just reboot: the change is gone.

**If it works, make it permanent:** add it to `GRUB_CMDLINE_LINUX_DEFAULT` in `/etc/default/grub`, then regenerate the config:

```
sudo grub-mkconfig -o /boot/grub/grub.cfg
```

On Debian and Ubuntu, use `sudo update-grub` instead. Other distributions may keep the file somewhere else.

## Check that it worked

```
$ cat /sys/class/drm/card*/device/mem_info_vis_vram_total
8589934592
```

That is the VRAM the CPU can see, in bytes. Here it went from 256 MB (`268435456`) to the full 8 GB.

To see which BAR sizes the card accepts (replace `01:00.0` with your card's address from `lspci`):

```
$ cat /sys/bus/pci/devices/0000:01:00.0/resource0_resize
0000000000003f00          # this RX 580: 256 MB to 8 GB
```

## Why it works

This board's BIOS has no "Above 4G Decoding" or "Resizable BAR" option, so the RX 580 only exposed **256 MB** of its VRAM to the CPU. The FX's northbridge (`1022:1601`) can route a 64-bit window, but the BIOS never sets one up.

The kernel has a fix for exactly these CPUs (`pci_amd_enable_64bit_bar`, in `arch/x86/pci/fixup.c`) that programs the window straight into the registers. It is off by default. Once the window exists, `amdgpu` resizes the BAR by itself at boot.

## Results in Red Dead Redemption 2

Same scene, same settings, Vulkan:

| | 256 MB BAR | 8 GB BAR |
|---|---|---|
| FPS | 27–32 | **~58** |
| Frame time | 18–133 ms | 11.6–23.4 ms |
| GPU usage | 47–63% | 84–100% |
| Kernel time in the submission thread | 72% | ~2% |

With the small BAR, neither the CPU nor the GPU was maxed out. The CPU-visible VRAM was full (250 of 256 MB), and one game thread spent 72% of its time in the kernel, stuck in the command submission ioctl (`DRM_AMDGPU_CS`) while buffers were moved in and out of the window.

## Notes

- If a D3D12 game gets worse, turn it off for that game only with `VKD3D_CONFIG=no_upload_hvv` (vkd3d-proton).
- These boards are PCIe 2.0, so a game that *reads* from that memory may run slower.

The full specs, results and overclock of the test machine are in [Reference PC](reference-pc.md).
