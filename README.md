# FX-6300 Legacy Gaming PC

*[Versão em português](README.pt-BR.md)*

A 2012 AM3+ PC tuned for gaming on Linux in 2026: **AMD FX-6300 + RX 580 2048SP + Void Linux**, with a kernel built for Piledriver (`-march=bdver2`), a rebuilt Mesa, a validated overclock and a trimmed-down system that doesn't steal cycles from the game.

This is a hobby project. It holds the final setup and the build configs, for anyone who wants to put together something similar.

> ⚠️ The overclock, `mitigations=off` and the driver patch mentioned below all carry risk. This is a single-user gaming machine. Don't copy these configs to a server or to a machine with sensitive data.

---

## Start here (FX-6300 to FX-8350, Void Linux)

> ⚠️ **Beta:** `fx-tune.sh` has only been tested on a simulated system, not yet on a real installation. Run it with `--dry-run` first and keep a backup of your files.

[`fx-tune.sh`](fx-tune.sh) detects your hardware, explains each step in plain words and asks before changing anything. You don't need to know Linux well.

```sh
sudo xbps-install -S git
git clone https://github.com/deadlynch/fx6300-legacy-pc
cd fx6300-legacy-pc
bash fx-tune.sh
```

| | What it does |
|---|---|
| **Step 0: prepare Void** | Updates the system, enables the `nonfree` and `multilib` (32-bit) repositories, installs the AMD driver, Vulkan (64 and 32-bit) and Steam |
| **Recommended** | Memory/disk/network tweaks, GameMode, interrupts, a fix for some D3D12 games (Polaris only) and [Resizable BAR](#resizable-bar-on-an-fx-no-bios-support) |
| **Extra programs, optional** | Lutris + Wine, MangoHud, Protontricks, Gamescope and OBS Studio, one yes/no question each |
| **Advanced, optional** | RX 580 2048SP overclock in 3 levels, `mitigations=off` |
| **Not automated** | CPU overclock (it's done in the BIOS, and every chip and board is different), kernel and Mesa builds |

- **Fresh install?** Use Void's **XFCE glibc** image. The script stops after step 0 and asks for a reboot; open it again to continue. Undo doesn't remove the programs installed in step 0.
- **Resizable BAR is tested first** through a separate entry in the boot menu. Your normal boot only changes after you confirm it worked.
- **The GPU overclock** is first applied only until power off. It becomes permanent when you come back and confirm it was stable.
- `bash fx-tune.sh --check` only shows the diagnosis, `--dry-run` shows what would change, `--undo` reverts everything the script did.
- Only Void Linux is supported. On another distribution, use the files here as a reference.

### Which FX do you have?

| CPU | `-march` | Interrupts on |
|---|---|---|
| FX-6300, 6350 | `bdver2` | CPU4-5 |
| FX-8300, 8320, 8350, 8370 | `bdver2` | CPU6-7 |
| FX-4300, 4350 | `bdver2` | not worth it with 4 cores |
| FX-4100, 6100, 8120, 8150 (Bulldozer) | **`bdver1`** | last two cores |

**Only the FX-6300 was tested.** The others follow from the architecture. A kernel or Mesa built with `bdver2` can crash or not boot at all on a Bulldozer.

**FX-8350 owners:** it is a 125 W chip (the 6300 is 95 W). On entry-level boards like this one the VRM gets much hotter, so don't copy the overclock or the 1.35 V below.

---

## Contents

- [Start here](#start-here-fx-6300-to-fx-8350-void-linux)
- [Hardware](#hardware)
- [Results](#results)
- [BIOS and CPU overclock](#bios-and-cpu-overclock)
- [RAM](#ram)
- [GPU (RX 580)](#gpu-rx-580)
  - [Resizable BAR on an FX (no BIOS support)](#resizable-bar-on-an-fx-no-bios-support)
- [Kernel (linux-tkg)](#kernel-linux-tkg)
- [Mesa rebuilt for bdver2](#mesa-rebuilt-for-bdver2)
- [System tweaks](#system-tweaks)
- [Repository layout](#repository-layout)

---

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
| Red Dead Redemption 2 (Proton, Vulkan) | 1080p + FSR 2 Quality, lighting/AO/shadows on High, Ultra textures, async compute **off** | 58–60 FPS (was 27–32 before [Resizable BAR](#resizable-bar-on-an-fx-no-bios-support)) |

Platform microbenchmarks (4.2 GHz):

| Test | Value |
|---|---|
| `7z b` (6 threads) | ~21,550 MIPS |
| L3 latency | ~21 ns |
| RAM latency | ~62–68 ns |
| memcpy | ~6.2 GB/s |
| VRAM bandwidth (OpenCL copy, 2000 MHz) | ~195 GB/s |

---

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

---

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

---

## GPU (RX 580)

| Setting | Value |
|---|---|
| Core | 1284 MHz (stock) |
| VRAM | **2000 MHz** (stock 1750) |
| Power cap | **140 W** (stock 120 W; RDR2 was hitting the limit and the clock dropped to ~1230 MHz) |

- `amdgpu.ppfeaturemask=0xffffffff` in GRUB unlocks overdrive.
- `amdgpu.vm_size=512` raises the GPU's virtual address space to 512 GB. The driver's default is 3× your RAM, rounded up to a power of two: 128 GB here with 24 GB of RAM, 64 GB with 16 GB. D3D12 games that use a lot of sparse resources through vkd3d-proton (e.g. Attack on Titan 3) run out of it and crash while loading. **Polaris only:** newer cards already default to far more.
- The overclock is applied at boot by the runit service [`system/runit/rx580-oc/run`](system/runit/rx580-oc/run), which calls [`gpu/rx580-oc`](gpu/rx580-oc): a script with built-in limits (`show | sclk | mclk | power | perf | reset`).
- `MESA_SHADER_CACHE_MAX_SIZE=10G` so shaders aren't recompiled between sessions.

### Resizable BAR on an FX (no BIOS support)

**This is the single biggest win in this repository.** The M5A78L-M's BIOS has no "Above 4G Decoding" or "Resizable BAR" option, so the RX 580 only exposes **256 MB** of its VRAM to the CPU. One kernel parameter gets all 8 GB:

```
pci=big_root_window
```

> **It only works on AMD Family 15h:** FX chips and the APUs of that era (Trinity, Richland, Kaveri, Carrizo, Stoney Ridge). Not on Phenom II, not on Intel. Ryzen uses the BIOS option instead. It is also a hack, so **read the warnings and test it for a single boot first: [full guide](REBAR.en.md)**.

**What the problem looks like.** In Red Dead Redemption 2 (Vulkan), neither the CPU nor the GPU was anywhere near its limit, yet the game wouldn't go past 27–32 FPS. The CPU-visible VRAM was full (250 of 256 MB, in `mem_info_vis_vram_used`), and one game thread spent **72% of its time in the kernel** and 3% in the game itself. It was stuck in the command submission ioctl (`DRM_AMDGPU_CS`) while the kernel moved buffers in and out of the window. On an FX, that eats a whole core.

| RDR2, same scene and settings | 256 MB BAR | 8 GB BAR |
|---|---|---|
| FPS | 27–32 | **~58** |
| Frame time | 18–133 ms | 11.6–23.4 ms |
| GPU usage | 47–63% | 84–100% |
| Kernel time in the submission thread | 72% | ~2% |

To diagnose another game, compare `user` and `sys` time per thread in `/proc/<pid>/task/*/stat`. A thread with a lot of `sys` whose `/proc/<pid>/task/<tid>/syscall` points to ioctl `0xc0186444` is this case.

**Notes:**

- D3D12 (vkd3d-proton) and D3D11 (DXVK) games also start using the large BAR. If one gets worse, turn it off for that game only: `VKD3D_CONFIG=no_upload_hvv` (vkd3d-proton).
- This is PCIe 2.0. CPU writes to VRAM go over the bus, so a game that *reads* from that memory may run slower. In practice the gain outweighs the loss.
- In RDR2, **async compute on RADV/Polaris dropped it to 16–21 FPS**: leave it off.

### VRAM priority for the game (dmem cgroup, optional)

When VRAM fills up, the driver has to move something to system RAM, and it may pick the game's own data, which causes stutter. The kernel's `dmem` cgroup lets the focused program keep its VRAM. **It only matters when VRAM is full**; otherwise FPS doesn't change. I haven't measured the gain on this PC.

| Piece | What it does |
|---|---|
| [`kernel/dmem.myfrag`](kernel/dmem.myfrag) | `CONFIG_CGROUP_DMEM=y`. **Void's stock kernels (6.18 and 7.3) have it off**, so this needs a custom kernel. To check yours: `ls /sys/fs/cgroup/dmem.capacity` |
| [dmemcg-booster](https://github.com/Nitrux/dmemcg-booster) (Nitrux's fork of [Valve's](https://gitlab.steamos.cloud/holo/dmemcg-booster), MIT) | service that protects the focused program's VRAM. Not included here: build it from source |
| [`vram/dmemcg-x11-agent`](vram/dmemcg-x11-agent) | tells the service which window is focused, once a second. **X11 only** |

```sh
# 1. build the service (same version used here)
sudo xbps-install -S git cargo pkg-config dbus-devel xdotool
git clone https://github.com/Nitrux/dmemcg-booster
cd dmemcg-booster
git checkout c27232059474d895743d60b32e78187f136ef2de
cargo build --release --locked
sudo install -m 755 target/release/dmemcg-booster /usr/local/bin/

# 2. install the agent, the settings and the service (paths assume both folders are side by side)
cd ../fx6300-legacy-pc/vram
sudo install -m 755 dmemcg-x11-agent /usr/local/bin/
sudo install -D -m 644 00-global.conf /etc/dmemcg-booster/00-global.conf
sudo install -D -m 755 runit/dmemcg-booster/run /etc/sv/dmemcg-booster/run
sudo ln -s /etc/sv/dmemcg-booster /var/service/
install -D -m 644 dmemcg-x11-agent.desktop ~/.config/autostart/dmemcg-x11-agent.desktop
```

Log out and back in. With a game focused, this should show your card and a number above 0:

```sh
grep -H . /sys/fs/cgroup/dmemcg-booster.focused/dmem.low
```

To undo:

```sh
sudo rm /var/service/dmemcg-booster
rm ~/.config/autostart/dmemcg-x11-agent.desktop
```

- Whatever is focused gets the priority, the browser included. To limit it to some programs, see the [Nitrux wiki](https://github.com/Nitrux/dmemcg-booster/wiki).
- Some people report stutter **caused** by dmemcg-booster. If your games get worse, undo it.
- `fx-tune.sh` doesn't install this, because it would do nothing on the stock kernel.

### Driver patch (optional)

The kernel uses a custom amdgpu patch (`userptr` fast path), published at [deadlynch/phenom-kernel-patches](https://github.com/deadlynch/phenom-kernel-patches). It **weakens a security check**: read the caveats before using it.

---

## Kernel (linux-tkg)

Built with [linux-tkg](https://github.com/Frogging-Family/linux-tkg). Files are in [`kernel/`](kernel/):

| File | Contents |
|---|---|
| [`customization.cfg`](kernel/customization.cfg) | tkg config |
| [`fx6300.myfrag`](kernel/fx6300.myfrag) | AMD vendor only, no Intel/pstate/SGX/TDX, acpi-cpufreq + CPB, k10temp/fam15h_power/it87, NTSYNC, fq_codel/fq/cake qdiscs, no built-in cmdline |
| [`extras.myfrag`](kernel/extras.myfrag) | Controllers (Steam, generic, BT HID), USB tethering, binfmt_misc, etc. |
| [`dmem.myfrag`](kernel/dmem.myfrag) | `CONFIG_CGROUP_DMEM` |
| [`fx6300-modprobed.db`](kernel/fx6300-modprobed.db) | 233 modules: the kernel ends up with ~300 modules instead of ~5,400 |

> ⚠️ **Don't build with this module list on another PC.** It only has the drivers of this machine: on yours, network, sound or even the disk may be missing. Generate your own with [modprobed-db](https://github.com/graysky2/modprobed-db), or set `_modprobeddb="false"`. Always keep Void's stock kernel installed as a fallback.

Main choices in `customization.cfg`:

```sh
_version="7.3-latest"
_compiler="llvm"          # clang + lld
_lto_mode="thin"          # ThinLTO
_llvm_polly="1"
_processor_opt="bdver2"   # -march=bdver2 (Piledriver)
_cpusched="eevdf"
_timer_freq="1000"
_tickless="2"
_default_cpu_gov="ondemand"
_aggressive_ondemand="true"
_modprobeddb="true"
_NR_CPUS_value="8"
_fsync_backport="true"
_mglru="true"
_user_patches="true"      # amdgpu patch in linux73-tkg-userpatches/
_config_fragments="true"  # *.myfrag
```

linux-tkg also changes some kernel defaults that you won't get on a stock kernel: `vm.vfs_cache_pressure=50`, `vm.page-cluster=0` and a very high `vm.max_map_count`. `fx-tune.sh` sets the first two, and raises `max_map_count` to 1048576.

Build time: ~43 min on the FX itself (6 threads).

### Installing on Void

tkg's `install.sh` ("Generic" distro) doesn't install on Void, which has no `installkernel`. Manual install:

```sh
K=7.3.10-tkg-eevdf-llvm
sudo make modules_install LLVM=1 INSTALL_MOD_STRIP=1
sudo cp arch/x86/boot/bzImage /boot/vmlinuz-$K
sudo cp System.map /boot/System.map-$K
sudo cp .config /boot/config-$K
cd /    # Void's hooks use relative paths: you must be at the root
sudo /etc/kernel.d/post-install/20-initramfs linux $K
sudo /etc/kernel.d/post-install/50-grub linux $K
```

With [`system/dracut/10-hostonly.conf`](system/dracut/10-hostonly.conf), the initramfs has ~98 modules. Keep the previous kernel in GRUB as a fallback.

### Command line

[`system/grub-cmdline.txt`](system/grub-cmdline.txt):

```
amdgpu.ppfeaturemask=0xffffffff amdgpu.vm_size=512 pci=big_root_window mitigations=off loglevel=4
processor.max_cstate=1 nowatchdog nmi_watchdog=0 tsc=reliable transparent_hugepage=always ahci.mobile_lpm_policy=1
```

| Parameter | Why |
|---|---|
| `mitigations=off` | turns off the CPU vulnerability protections. Faster at some tasks, **less safe**: not for a PC used for banking or work |
| `nowatchdog nmi_watchdog=0` | turns off the kernel's hang detectors |
| `tsc=reliable` | trusts the CPU's clock without checking it. Only use it if `current_clocksource` is already `tsc` |
| `transparent_hugepage=always` | uses large memory pages whenever possible |
| `ahci.mobile_lpm_policy=1` | keeps the SATA link at full power |

The others are explained in the [CPU](#bios-and-cpu-overclock) and [GPU](#gpu-rx-580) sections.

---

## Mesa rebuilt for bdver2

Rebuilt in [void-packages](https://github.com/void-linux/void-packages) with:

- `common/build-profiles/x86_64.sh`: `XBPS_TARGET_CFLAGS="-march=bdver2 -mtune=bdver2"`
- `etc/conf`: `XBPS_CFLAGS="-O3 -pipe"`, `XBPS_MAKEJOBS=6`
- Template updated to 26.3.1, without `anti-lag` and `virtio`/venus

Full patch: [`mesa/void-packages-bdver2-mesa-26.3.1.patch`](mesa/void-packages-bdver2-mesa-26.3.1.patch).

After installing, **hold the packages** (`xbps-pkgdb -m hold mesa ...`), or the next `xbps-install -Su` will go back to the generic build. Update the whole graphics stack together (mesa, mesa-vaapi, libgbm...) to keep hardware encoding working.

Only the 64-bit packages were rebuilt. The 32-bit ones are Void's generic build (26.2.7), so 32-bit games don't use this Mesa.

---

## System tweaks

### CPU and scheduler

- **Aggressive `ondemand` governor** for everyday use (up_threshold 63, sampling_down_factor 5): goes from 1.4 to 4.2 GHz in ~5 ms.
- **GameMode** switches to `performance` + GPU on `high` while a game runs: [`system/gamemode.ini`](system/gamemode.ini). `pin_cores=no` / `park_cores=no` so it leaves thread affinity alone. The user must be in the `gamemode` group.
- [`system/runit/cpu-governor`](system/runit/cpu-governor/run): applies the governor after `acpi_cpufreq` loads. It also **turns C1 off while a process named `totk*` or `savagewind*` runs**: idle cores then spin at 100%, which lowers wake-up latency but heats the CPU and VRM. Remove that part if you don't want it. `fx-tune.sh` doesn't install this service.
- `kernel.sched_autogroup_enabled = 0`: [`90-gaming.conf`](system/sysctl.d/90-gaming.conf).

### Interrupts away from the game

[`system/runit/irq-affinity`](system/runit/irq-affinity/run) sends GPU, network, SATA, audio and USB interrupts to **CPU4-5** (module 3) and leaves modules 1-2 (CPU0-3) free for the game. Don't install `irqbalance`: it undoes this.

### Memory and disk

- **12 GB lz4 zram** with priority 100: [`system/runit/zram`](system/runit/zram/run)
- `vm.swappiness = 150` (with zram), `dirty_bytes` 1 GB / `dirty_background_bytes` 256 MB: [`95-fx6300.conf`](system/sysctl.d/95-fx6300.conf)
- **THP `always`**
- SSDs on **mq-deadline**: [`60-ioschedulers.rules`](system/udev/60-ioschedulers.rules)
- btrfs `noatime,compress=zstd:1,ssd,discard=async,space_cache=v2`

### Network

- BBR + fq_codel: [`60-rede.conf`](system/sysctl.d/60-rede.conf). fq_codel has to be in the kernel (it is in `fx6300.myfrag`).
- **EEE off** on the RTL8168f, through the udev rule [`70-enp3s0-eee-off.rules`](system/udev/70-enp3s0-eee-off.rules) and the NetworkManager dispatcher [`90-enp3s0-eee-off`](system/networkmanager/90-enp3s0-eee-off), because r8169 turns EEE back on at every link up.

### Miscellaneous

- Monitor that doesn't advertise 1080p in its EDID → modeline in [`system/xorg/10-monitor.conf`](system/xorg/10-monitor.conf) (applies to LightDM and the session).
- No automatic tuning tools running in the background (CoreCtrl and the like): GameMode handles the CPU and GPU while a game runs.

---

## Repository layout

```
fx-tune.sh                   interactive setup for Void Linux
tests/                       tests it on a fake system, without touching the PC
REBAR.en.md                  Resizable BAR guide
README.pt-BR.md              this README in Portuguese
kernel/
  customization.cfg          linux-tkg config
  fx6300.myfrag              config fragment: AMD only, sensors, qdiscs
  extras.myfrag              controllers, tethering, miscellaneous
  dmem.myfrag                dmem cgroup (VRAM priority)
  fx6300-modprobed.db        module list (modprobed-db)
mesa/
  void-packages-bdver2-mesa-26.3.1.patch
vram/                        focus agent and service for dmemcg-booster
gpu/
  rx580-oc                   RX 580 overclock through sysfs, with limits
system/
  grub-cmdline.txt
  gamemode.ini               ~/.config/gamemode.ini
  sysctl.d/                  /etc/sysctl.d/
  udev/                      /etc/udev/rules.d/
  runit/                     /etc/sv/<service>/run (ln -s /etc/sv/<service> /var/service/)
  dracut/                    /etc/dracut.conf.d/
  networkmanager/            /etc/NetworkManager/dispatcher.d/
  xorg/                      /etc/X11/xorg.conf.d/
```

Comments inside some scripts and configs are in Portuguese. Interface names (`enp3s0`) and the `rx580-oc` limits are for **this** machine: adjust them to yours before using anything.
