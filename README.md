# FX Void: a gaming system for AMD FX PCs

*[Versão em português](README.pt-BR.md)*

**More performance and more years of use for old PCs.**

A Linux image that turns an old AMD FX PC into a gaming machine, already set up. Install, log in, play. **You don't need to know Linux.**

![Desktop with the Steam, Heroic, Discord, Firefox and FX Center icons](docs/img/desktop-en.png)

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

**AMD only, from end to end.** AMD's open driver is what makes these tweaks possible ([here's why](#why-only-amd-graphics-cards)). NVIDIA and Intel are not supported: with a GT 710, GT 730 or GT 1030 you'll see no gain, and many games may not even start. The installer warns you if your card isn't supported, but doesn't stop you.

## Read this before installing

- **It's for gaming only.** It turns off processor security protections to gain speed. Don't use it for work, banking or sensitive data.
- **It completely erases every disk you pick.** There is no option to keep Windows on the same disk.
- **Some online games don't run on Linux** because of their anti-cheat, such as Valorant and Fortnite.
- **Results vary by game.** On the [reference PC](docs/reference-pc.md), Red Dead Redemption 2 went from 27-32 to about 58 FPS with Resizable BAR. That PC is overclocked and has a newer graphics driver than the image, so your result may differ. Some games may gain nothing.

## Installing

1. **[Download the image](https://github.com/deadlynch/fx6300-legacy-pc/releases)** (the `.iso` file) **and write it to a USB stick** with one of these free programs:
   - **[balenaEtcher](https://etcher.balena.io)** (Windows, Mac and Linux), the simplest: pick the image, pick the USB stick and click **Flash**.
   - **[Rufus](https://rufus.ie/en/)** (Windows only): pick the USB stick and the image and click **Start**. If it asks for the write mode, choose **DD Image**.

   Copying the `.iso` file onto the USB stick doesn't work. After writing, Windows may ask to format the USB stick: **click Cancel**.
2. **Start the PC from the USB stick.** When it turns on, press the boot menu key: F8 on ASUS, F12 on Gigabyte, F11 on MSI and ASRock.
3. **Follow the installer,** which opens by itself: language, disk, your name and a password.
4. **Restart, remove the USB stick and connect to the internet.** Steam, Heroic (Epic and GOG) and Discord install themselves.

![Installer asking you to choose a language](docs/img/installer.png)

The first time you log in, the **FX Center** opens. It shows whether your PC is all right, updates the system and copies a report, with no personal data, that you can use to ask for help.

![FX Center with the games buttons, the PC check and maintenance](docs/img/center-en.png)

*Pictures taken in a virtual machine, which has no AMD card. That's why two items are red: on a supported PC, they turn green.*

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

![Applications menu](docs/img/menu-en.png)

The screen never turns off or locks by itself, so it won't get in the way when you play with a controller.

## Updates

The **Update the system** button in the FX Center updates everything **except the FX kernel**. That one stays at the image's version and gets no security fixes. It also carries an `amdgpu` patch that [weakens a security check](https://github.com/deadlynch/phenom-kernel-patches).

## FAQ

### Why does this project exist?

To **get more performance and more years of use out of old hardware**.

Many AMD FX PCs still work well but have been left behind. Part of their slowness in games isn't just age: it comes from features the hardware has that were never turned on. The biggest example is Resizable BAR, which the processor allows but the BIOS doesn't offer.

The goal is to let more people play with what they already have, or with used, more affordable parts, without buying a new PC or knowing Linux. And every PC that stays in use is one less in the trash.

It's no miracle: an FX won't become a modern processor, and very demanding games will still be demanding. The idea is to get everything it can still give.

### Why Void Linux as the base?

- **It's light.** Few programs run in the background, which matters on an old processor.
- **It stays up to date without version jumps.** New kernels and graphics drivers arrive continuously, with no yearly reinstall.
- **It's easy to customize.** Void provides the tools to build your own image, with our own kernel and packages.
- **The reference PC already ran it.** The tweaks were created and measured there.

The price is a smaller community than Ubuntu's or Fedora's, with fewer tutorials. That's why the image comes already set up and includes the FX Center.

### Why only AMD graphics cards?

Because the project depends on an open driver that is part of the system itself:

| | AMD | NVIDIA |
|---|---|---|
| **Gaming driver** | Open: `amdgpu` in the kernel, plus Mesa | Closed. On newer cards, only the kernel part is open |
| **Installation** | Already in the system | Separate. It must be built for each kernel, including ours |
| **Older cards** | Stay on the same driver | Depend on old driver versions that NVIDIA stops updating |
| **Resizable BAR without BIOS help** | The driver expands memory access by itself | The community's open driver (nouveau) doesn't do it, and the official one hasn't been tested here |
| **Fixing or tuning** | We can read, measure and change the code | Only NVIDIA can change the closed part |

This isn't a criticism of NVIDIA cards: they do work on Linux, but this image's tweaks weren't made for them. Even on AMD, the card's firmware is closed.

### Will there be an NVIDIA version? What about Intel Arc?

**NVIDIA:** maybe in the future, as a separate image. There is no date. **Intel Arc:** its driver is open too, but we have no card to test, and the image doesn't include its Vulkan driver.

### Why does the card need Resizable BAR?

Because it's the project's biggest win. Without it, the CPU sees only **256 MB** of the card's memory at a time. When a game needs more, the FX spends its time moving data instead of running the game. With it, the CPU can reach all of that memory.

AM3+ motherboards don't usually have this option in the BIOS. Here the kernel opens the path in the processor, and AMD's driver does the rest. [Technical details](docs/rebar.md).

### Which cards work? Does it have to be an RX?

What matters is that the card **offers the feature**, not its name. The installer checks this on your PC and tells you.

| Card | Status |
|---|---|
| **RX 580** | Tested, with all 8 GB reachable |
| **Other RX cards (400, 500, Vega, 5000 and newer)** | Should work, but not tested |
| **RX 6400 and RX 6500 XT** | Not recommended: they use only 4 PCIe lanes, and FX motherboards are PCIe 2.0 or older |
| **R7, R9 and HD** | Varies by model. The installer tells you whether yours works |

Tried another card? [Let us know](https://github.com/deadlynch/fx6300-legacy-pc/issues/new/choose).

### What if my card doesn't have Resizable BAR?

The system still installs, but without its main gain. If the card is AMD, the other tweaks still apply.

### Why do some FX chips use a different kernel?

The FX kernel uses instructions that only exist from Piledriver on, such as the FX-6300 and FX-8350. Bulldozer chips, such as the FX-6100 and FX-8150, can't start it, so the installer uses Void's kernel. They **still get Resizable BAR** and the other tweaks, except video memory priority.

### Does it work on Ryzen, Phenom II or Intel?

That's not the goal. The Resizable BAR trick only exists on AMD processors from the FX family. On a Ryzen, just turn the option on in the BIOS.

### Will there be versions for other platforms, such as Intel and Ryzen?

Maybe. It depends on the results with FX chips and on how far the project grows. There is no date and no promise: the focus now is making the FX version work well.

Each platform would need its own kernel, tweaks and testing on real PCs. If you'd like a version for yours, [tell us what PC you have](https://github.com/deadlynch/fx6300-legacy-pc/issues/new/choose) and whether you can help test.

### Why turn off the processor's protections?

Protections against flaws such as Spectre cost performance, and that hurts more on an old processor. Turning them off is a trade: more speed, less security. That's why the image is for gaming only. **Safe mode** keeps the protections on.

### Is it faster than Windows?

We haven't measured it, so we make no promises. Our comparison is on Linux itself, with and without Resizable BAR.

### Does the image overclock anything?

No. It only leaves the card's tuning controls unlocked for those who want them. The [reference PC](docs/reference-pc.md)'s overclock is not included.

### Can I keep Windows?

Only on another disk. The installer completely erases the disks you pick and leaves the others alone. To switch systems, use your motherboard's boot menu.

### I already use another Linux. Do I need to reinstall?

No. The main tweak works on other distributions: follow the [Resizable BAR guide](docs/rebar.md).

## For the curious

- [Building the image](iso/README.md) (in Portuguese)
- [Resizable BAR on an FX](docs/rebar.md), for any Linux distribution
- [The reference PC](docs/reference-pc.md): hardware, results, overclock and kernel parameters
