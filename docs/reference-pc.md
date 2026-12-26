# Reference PC: FX-6300 + RX 580

*[Versão em português](reference-pc.pt-BR.md)*

> This is the machine the project is tested on. The overclock below and the custom Mesa **are not in the image**, and the results are from **this** PC, measured before the image existed. Don't copy the overclock: every chip and motherboard is different.

## Hardware

| Component | Model | Notes |
|---|---|---|
| CPU | AMD FX-6300 (Piledriver, 3 modules / 6 cores) | Fixed 4.2 GHz (stock 3.5 / turbo 4.1) |
| Motherboard | ASUS M5A78L-M/USB3 (AMD 760G + SB710) | BIOS 2101, **extra fans on the VRM** |
| RAM | 24 GB DDR3 (4+8 / 4+8, symmetric dual channel) | DDR3-1600 9-9-9-24 2T |
| GPU | Radeon RX 580 2048SP (Polaris 20 XL) | 8 GB Samsung GDDR5, VRAM at 2000 MHz |
| Storage | 2× Kingston A400 240 GB | btrfs: RAID0 data, RAID1 metadata, zstd:1 |
| Network | Realtek RTL8168f (r8169) | EEE off |
| OS | Void Linux (glibc), runit, XFCE, LightDM | |
| Kernel | 7.3.10-tkg-eevdf-llvm | clang + ThinLTO, `-march=bdver2`, 1000 Hz |
| Mesa | 26.3.1, built locally | `-O3 -march=bdver2` |

## Results

| Game | Settings | Result |
|---|---|---|
| Gears of War: Reloaded (Proton, D3D12) | 1080p, high preset | 60 FPS |
| Warhammer 40,000: Dawn of War IV (Proton, D3D11/DXVK) | 1080p, everything on Medium | 60 FPS |
| Silent Hill 2 Remake (Proton, DX12) | capped at 30 + Lossless Scaling Frame Gen (lsfg-vk) 2× | 60 on screen |
| Red Dead Redemption 2 (Proton, Vulkan) | 1080p + FSR 2 Quality, lighting/AO/shadows on High, Ultra textures, async compute **off** | 58–60 FPS (was 27–32 before [Resizable BAR](rebar.md)) |

Platform microbenchmarks (4.2 GHz):

| Test | Value |
|---|---|
| `7z b` (6 threads) | ~21,550 MIPS |
| L3 latency | ~21 ns |
| RAM latency | ~62–68 ns |
| memcpy | ~6.2 GB/s |
| VRAM bandwidth (OpenCL copy, 2000 MHz) | ~195 GB/s |

## BIOS and CPU overclock

| Option | Value |
|---|---|
| Multiplier | 21× (4.2 GHz) |
| CPU Over Voltage | **1.35 V** (on this board it is the **absolute** voltage, not an offset) |
| Load-Line Calibration | Auto |
| APM / Turbo Core | Off |
| Cool'n'Quiet | On (idle drops to ~1.0 V even with a fixed voltage) |
| CPU-NB | 2000 MHz, VDDNB Auto |
| HyperTransport | 2600 MHz |

Under load: Vcore 1.34–1.38 V, CPU ~47 °C, board ~49 °C. Validated with bursty loads (7z, xz, openssl, spinning with pauses) and hours of gaming.

- Use a **manual Vcore**: on this ASUS board, Auto raises the voltage far more than needed once you go past the stock clock.
- `processor.max_cstate=1` in GRUB: with the overclock and a fixed voltage, the CPU is stable at idle when limited to C1.

## Kernel parameters

The image uses the same parameters as this PC:

```
pci=big_root_window mitigations=off loglevel=4 nowatchdog nmi_watchdog=0
transparent_hugepage=always ahci.mobile_lpm_policy=1
amdgpu.vm_size=512 amdgpu.ppfeaturemask=0xffffffff processor.max_cstate=1 tsc=reliable
```

- `amdgpu.vm_size=512` is only added for Polaris cards (RX 400 and 500).
- `ppfeaturemask`, `max_cstate` and `tsc=reliable` are only added along with the tkg kernel.
- **No overclock?** `processor.max_cstate=1` may prevent the maximum turbo and uses more power at idle. To remove it, edit `/etc/default/grub` and run `sudo update-grub`.
- **Freezes or wrong time?** Remove `tsc=reliable` the same way.
- Safe mode uses none of them, only `loglevel=4`.

## RAM

**4+8 / 4+8 = 24 GB symmetric, DDR3-1600 9-9-9-24 2T, timings and voltage on Auto.** With 2 sticks per channel, 1600 is what the FX memory controller is rated for.

Always check "Total Memory" in the BIOS after any change. To see the real frequency (`dmidecode` shows the SPD one), use the controller's registers (`setpci -s 00:18.x`):

| Register | What it's for |
|---|---|
| `F1x10C` | DctCfgSel: selects DCT0/DCT1 (**always set it back to 0**) |
| `F2x40–4C` | Chip select base: bit 0 = enable, bit 2 = TestFail |
| `F2x94` | [4:0] MemClkFreq (`0x12` = 1600), bit 20 = 2T |
| `F2x200` | Tras / Trp / Trcd / Tcl |
| `F2x110` | Channel interleaving |
| `F5x160` | NB P-state (the NB's real clock) |

## RX 580 2048SP overclock

| Setting | Value |
|---|---|
| Core | 1284 MHz (stock) |
| VRAM | 2000 MHz (stock 1750) |
| Power limit | 140 W (stock 120 W) |

Needs `amdgpu.ppfeaturemask=0xffffffff`, which already comes with the tkg kernel in the image. The [`rx580-oc`](../gpu/rx580-oc) script has safety limits and only accepts this model; [`rx580-oc.run`](../gpu/rx580-oc.run) is the service that applies it at boot. In RDR2, keep **async compute off**: it tanks FPS on this card.
