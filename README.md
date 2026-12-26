# FX Void: a gaming system for AMD FX PCs

*[Versão em português](README.pt-BR.md)*

A Linux image that turns an old AMD FX PC into a gaming machine, already set up. Install, log in, play. **You don't need to know Linux.**

> ⚠️ **Beta: [download it here](https://github.com/deadlynch/fx6300-legacy-pc/releases).** Installing has only been tested in a virtual machine. The FX kernel started on an FX-6300 with an RX 580, with Resizable BAR on, but hasn't been tested with games yet.

Based on [Void Linux](https://voidlinux.org) with the XFCE desktop. **Unofficial**: not affiliated with the Void Linux project.

## Will it work on my PC?

| You need | |
|---|---|
| **Processor** | AMD FX (FX-4100 to FX-9590) |
| **Graphics card** | AMD, with Resizable BAR support. The tweak has only been tested on the RX 580 |
| **Disk** | 25 GB or more. Every disk you pick **will be completely erased** |
| **USB stick** | 4 GB or more, which will also be erased |
| **Internet** | To download Steam, Heroic and Discord on first use |

**AMD only, from end to end.** AMD's open driver is what makes these tweaks possible. NVIDIA and Intel are not supported: with a GT 710, GT 730 or GT 1030 you'll see no gain, and many games may not even start. The installer warns you if your card isn't supported, but doesn't stop you.

## Read this before installing

- **It's for gaming only.** It turns off processor security protections to gain speed. Don't use it for work, banking or sensitive data.
- **It completely erases every disk you pick.** There is no option to keep Windows on the same disk.
- **Some online games don't run on Linux** because of their anti-cheat, such as Valorant and Fortnite.
- **Results vary by game.** On the [reference PC](docs/reference-pc.md), Red Dead Redemption 2 went from 27-32 to about 58 FPS with Resizable BAR. That PC is overclocked and has a newer graphics driver than the image, so your result may differ. Some games may gain nothing.

## Installing

1. **[Download the image](https://github.com/deadlynch/fx6300-legacy-pc/releases)** (the `.iso` file) **and write it to a USB stick** with [balenaEtcher](https://etcher.balena.io), which runs on Windows, Mac and Linux.
2. **Start the PC from the USB stick.** When it turns on, press the boot menu key: F8 on ASUS, F12 on Gigabyte, F11 on MSI and ASRock.
3. **Follow the installer,** which opens by itself: language, disk, your name and a password.
4. **Restart, remove the USB stick and connect to the internet.** Steam, Heroic (Epic and GOG) and Discord install themselves.

The first time you log in, the **FX Center** opens. It shows whether your PC is all right, updates the system and copies a report, with no personal data, that you can use to ask for help.

### PC froze while starting?

Restart it and pick **Safe mode** in the menu. It uses Void's kernel, without Resizable BAR and with the processor protections on.

### Using more than one disk

| Option | What it does |
|---|---|
| **Use as one** (RAID 0) | More space and speed. If any disk fails, **you lose everything** |
| **Mirror** (RAID 1) | Keeps everything on two disks, with less space. If one fails, the PC still starts and tells you to replace it |

Mirroring is not a backup: a deleted file is gone from both disks.

## What's already set up

| | |
|---|---|
| **Resizable BAR** | The biggest win: the CPU can reach all the card's memory, with no BIOS support needed. [How it works](docs/rebar.md) |
| **FX kernel** | linux-tkg 7.3.11 built for Piledriver (`bdver2`). First-generation FX chips (4100, 6100, 8120, 8150) use Void's kernel, because they lack the needed instructions |
| **Video memory** | The program in focus gets priority when it fills up. FX kernel only |
| **Less stutter** | Compressed memory (zram), a bigger shader cache, and disk, network and interrupt tweaks |
| **Games** | Steam, Heroic and Discord, GameMode and an FPS counter: right Shift + F12 in Steam games |
| **Emulators** | System limits already set for RPCS3, Lutris and Wine, which are not installed |
| **Controllers and headsets** | Bluetooth and Steam's controller rules |
| **Everyday use** | Firefox, .zip and .7z files, PDF, videos, screenshots (Print Screen) and Windows drives |

The screen never turns off or locks by itself, so it won't get in the way when you play with a controller.

## Updates

The **Update the system** button in the FX Center updates everything **except the FX kernel**. That one stays at the image's version and gets no security fixes. It also carries an `amdgpu` patch that [weakens a security check](https://github.com/deadlynch/phenom-kernel-patches).

## For the curious

- [Building the image](iso/README.md) (in Portuguese)
- [Resizable BAR on an FX](docs/rebar.md), for any Linux distribution
- [The reference PC](docs/reference-pc.md): hardware, results, overclock and kernel parameters
