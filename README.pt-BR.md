# FX-6300 Legacy Gaming PC

*[English version](README.md)*

Um PC AM3+ de 2012 tunado para jogar em 2026 no Linux: **AMD FX-6300 + RX 580 2048SP + Void Linux**, com kernel compilado para Piledriver (`-march=bdver2`), Mesa recompilado, overclock validado e um sistema enxugado para não roubar ciclo do jogo.

É um projeto de hobby. Aqui ficam a configuração final e as configs de build para quem quiser montar algo parecido.

> ⚠️ Overclock, `mitigations=off` e o patch de driver citado abaixo têm risco. Esta é uma máquina de jogo com um único usuário. Não copie as configs para um servidor ou para uma máquina com dados sensíveis.

---

## Comece por aqui (FX-6300 a FX-8350, Void Linux)

> ⚠️ **Beta:** o `fx-tune.sh` só foi testado em um sistema simulado, ainda não em uma instalação real. Rode antes com `--dry-run` e tenha um backup dos seus arquivos.

O [`fx-tune.sh`](fx-tune.sh) detecta seu hardware, explica cada etapa em linguagem simples e pergunta antes de mudar qualquer coisa. Não precisa entender muito de Linux.

```sh
sudo xbps-install -S git
git clone https://github.com/deadlynch/fx6300-legacy-pc
cd fx6300-legacy-pc
bash fx-tune.sh
```

| | O que faz |
|---|---|
| **Etapa 0: preparar o Void** | Atualiza o sistema, ativa os repositórios `nonfree` e `multilib` (32 bits), instala o driver AMD, Vulkan (64 e 32 bits) e Steam |
| **Recomendado** | Ajustes de memória, disco e rede, GameMode, interrupções, correção para alguns jogos D3D12 (só Polaris) e [Resizable BAR](#resizable-bar-num-fx-sem-suporte-no-bios) |
| **Programas extras, opcional** | Lutris + Wine, MangoHud, Protontricks, Gamescope e OBS Studio, uma pergunta para cada |
| **Avançado, opcional** | Overclock da RX 580 2048SP em 3 níveis, `mitigations=off` |
| **Não automatizado** | Overclock da CPU (é feito no BIOS, e cada chip e placa é diferente), compilação do kernel e do Mesa |

- **Acabou de instalar?** Use a imagem **XFCE glibc** do Void. O script para depois da etapa 0 e pede para reiniciar; abra de novo para continuar. O desfazer não remove os programas instalados na etapa 0.
- **O Resizable BAR é testado antes**, por uma entrada separada no menu de boot. Seu boot normal só muda depois que você confirmar que funcionou.
- **O overclock da GPU** vale primeiro só até desligar o PC. Fica permanente quando você volta e confirma que ficou estável.
- `bash fx-tune.sh --check` só mostra o diagnóstico, `--dry-run` mostra o que mudaria e `--undo` desfaz tudo o que o script fez.
- Só o Void Linux é suportado. Em outra distro, use os arquivos daqui como referência.

### Qual é o seu FX?

| CPU | `-march` | Interrupções em |
|---|---|---|
| FX-6300, 6350 | `bdver2` | CPU4-5 |
| FX-8300, 8320, 8350, 8370 | `bdver2` | CPU6-7 |
| FX-4300, 4350 | `bdver2` | não compensa com 4 núcleos |
| FX-4100, 6100, 8120, 8150 (Bulldozer) | **`bdver1`** | dois últimos núcleos |

**Só o FX-6300 foi testado.** Os demais são compatíveis pela arquitetura. Um kernel ou Mesa compilado com `bdver2` pode travar ou nem iniciar num Bulldozer.

**Se você tem um FX-8350:** ele é um chip de 125 W (o 6300 é de 95 W). Em placas de entrada como esta, o VRM esquenta bem mais, então não copie o overclock nem o 1,35 V abaixo.

---

## Sumário

- [Comece por aqui](#comece-por-aqui-fx-6300-a-fx-8350-void-linux)
- [Hardware](#hardware)
- [Resultados](#resultados)
- [BIOS e overclock da CPU](#bios-e-overclock-da-cpu)
- [Memória RAM](#memória-ram)
- [GPU (RX 580)](#gpu-rx-580)
  - [Resizable BAR num FX (sem suporte no BIOS)](#resizable-bar-num-fx-sem-suporte-no-bios)
- [Kernel (linux-tkg)](#kernel-linux-tkg)
- [Mesa recompilado para bdver2](#mesa-recompilado-para-bdver2)
- [Ajustes do sistema](#ajustes-do-sistema)
- [Estrutura do repositório](#estrutura-do-repositório)

---

## Hardware

| Componente | Modelo | Observação |
|---|---|---|
| CPU | AMD FX-6300 (Piledriver, 3 módulos / 6 núcleos) | 4,2 GHz fixo (padrão 3,5 / turbo 4,1) |
| Placa-mãe | ASUS M5A78L-M/USB3 (AMD 760G + SB710) | BIOS 2101, **fans extras no VRM** |
| RAM | 24 GB DDR3 (4+8 / 4+8, dual channel simétrico) | DDR3-1600 9-9-9-24 2T |
| GPU | Radeon RX 580 2048SP (Polaris 20 XL) | 8 GB GDDR5 Samsung, VRAM em 2000 MHz |
| Armazenamento | 2× Kingston A400 240 GB | btrfs: dados RAID0, metadados RAID1, zstd:1 |
| Rede | Realtek RTL8168f (r8169) | EEE desligado |
| SO | Void Linux (glibc), runit, XFCE, LightDM | |
| Kernel | 7.3.10-tkg-eevdf-llvm | clang + ThinLTO, `-march=bdver2`, 1000 Hz |
| Mesa | 26.3.1 compilado localmente | `-O3 -march=bdver2` |

## Resultados

| Jogo | Config | Resultado |
|---|---|---|
| Gears of War: Reloaded (Proton, D3D12) | 1080p, preset alto | 60 FPS |
| Warhammer 40,000: Dawn of War IV (Proton, D3D11/DXVK) | 1080p, tudo em Médio | 60 FPS |
| Silent Hill 2 Remake (Proton, DX12) | trava em 30 + Lossless Scaling Frame Gen (lsfg-vk) 2× | 60 na tela |
| Red Dead Redemption 2 (Proton, Vulkan) | 1080p + FSR 2 Qualidade, iluminação/AO/sombras em Alto, texturas Ultra, async compute **off** | 58–60 FPS (era 27–32 antes do [Resizable BAR](#resizable-bar-num-fx-sem-suporte-no-bios)) |

Microbenchmarks da plataforma (4,2 GHz):

| Teste | Valor |
|---|---|
| `7z b` (6 threads) | ~21.550 MIPS |
| Latência L3 | ~21 ns |
| Latência RAM | ~62–68 ns |
| memcpy | ~6,2 GB/s |
| Banda VRAM (OpenCL copy, 2000 MHz) | ~195 GB/s |

---

## BIOS e overclock da CPU

| Opção | Valor |
|---|---|
| Multiplicador | 21× (4,2 GHz) |
| CPU Over Voltage | **1,35 V** (nesta placa é a tensão **absoluta**, não um offset) |
| Load-Line Calibration | Auto |
| APM / Turbo Core | Off |
| Cool'n'Quiet | On (ocioso cai para ~1,0 V mesmo com tensão fixa) |
| CPU-NB | 2000 MHz, VDDNB Auto |
| HyperTransport | 2600 MHz |

Em carga: Vcore 1,34–1,38 V, CPU ~47 °C, placa ~49 °C. Validado com carga em rajadas (7z, xz, openssl, spin com pausas) e horas de jogo.

- Use **Vcore manual**: nesta ASUS o Auto sobe a tensão bem além do necessário quando se passa do clock de fábrica.
- `processor.max_cstate=1` no GRUB: com OC e tensão fixa, a CPU fica estável em repouso limitada a C1.

---

## Memória RAM

**4+8 / 4+8 = 24 GB simétrico, DDR3-1600 9-9-9-24 2T, timings e tensão Auto.** Com 2 pentes por canal, 1600 é a spec do controlador do FX.

Confira sempre o "Total Memory" na BIOS depois de qualquer mudança. Para ver a frequência real (o `dmidecode` mostra a do SPD), use os registradores do controlador (`setpci -s 00:18.x`):

| Registrador | Para quê |
|---|---|
| `F1x10C` | DctCfgSel: escolhe DCT0/DCT1 (**sempre volte para 0**) |
| `F2x40–4C` | Chip select base: bit 0 = enable, bit 2 = TestFail |
| `F2x94` | [4:0] MemClkFreq (`0x12` = 1600), bit 20 = 2T |
| `F2x200` | Tras / Trp / Trcd / Tcl |
| `F2x110` | Interleave entre canais |
| `F5x160` | P-state do NB (clock real do NB) |

---

## GPU (RX 580)

| Parâmetro | Valor |
|---|---|
| Núcleo | 1284 MHz (padrão) |
| VRAM | **2000 MHz** (padrão 1750) |
| Power cap | **140 W** (padrão 120 W; o RDR2 batia no teto e o clock caía para ~1230 MHz) |

- `amdgpu.ppfeaturemask=0xffffffff` no GRUB libera o overdrive.
- `amdgpu.vm_size=512` aumenta o espaço de endereços virtuais da GPU para 512 GB. O padrão do driver é 3× a sua RAM, arredondado para a potência de dois acima: 128 GB aqui, com 24 GB de RAM, e 64 GB com 16 GB. Jogos D3D12 que usam muitos recursos *sparse* via vkd3d-proton (ex.: Attack on Titan 3) esgotam esse espaço e fecham no carregamento. **Só para Polaris:** placas mais novas já têm um padrão bem maior.
- O OC é aplicado no boot pelo serviço runit [`system/runit/rx580-oc/run`](system/runit/rx580-oc/run), que chama [`gpu/rx580-oc`](gpu/rx580-oc): um script com limites (`show | sclk | mclk | power | perf | reset`).
- `MESA_SHADER_CACHE_MAX_SIZE=10G` para não recompilar shaders entre sessões.

### Resizable BAR num FX (sem suporte no BIOS)

*[English version](REBAR.en.md)*

**É o ajuste de maior impacto deste repositório.** O BIOS da M5A78L-M não tem "Above 4G Decoding" nem "Resizable BAR", então a RX 580 só expõe **256 MB** da VRAM para a CPU. O controlador de memória do FX (família 15h, `1022:1601`) consegue rotear uma janela de 64 bits, mas o BIOS nunca configura isso.

O kernel tem um ajuste específico para esses processadores (`pci_amd_enable_64bit_bar`, em `arch/x86/pci/fixup.c`) que programa essa janela direto nos registradores do controlador de memória. Ele vem desligado e é ativado por um parâmetro:

```
pci=big_root_window
```

Com a janela criada, o `amdgpu` vê que a placa aceita BAR maior e a redimensiona sozinho no boot:

```
$ cat /sys/bus/pci/devices/0000:01:00.0/resource0_resize
0000000000003f00          # a placa aceita de 256 MB a 8 GB
$ lspci -v -s 01:00.0 | grep prefetchable
Memory at be00000000 (64-bit, prefetchable) [size=8G]
$ cat /sys/class/drm/card0/device/mem_info_vis_vram_total
8589934592
```

**Como o problema aparece.** No Red Dead Redemption 2 (Vulkan), a CPU e a GPU ficavam as duas longe do limite, mas o jogo não passava de 27–32 FPS. A memória de VRAM visível pela CPU estava cheia (250 de 256 MB, em `mem_info_vis_vram_used`), e uma thread do jogo gastava **72% do tempo no kernel** e 3% no próprio jogo. Ela ficava presa no ioctl de envio de comandos (`DRM_AMDGPU_CS`), com o kernel remanejando buffers para dentro e para fora da janela. Num FX, isso consome um núcleo inteiro.

| RDR2, mesma cena e mesma config | BAR 256 MB | BAR 8 GB |
|---|---|---|
| FPS | 27–32 | **~58** |
| Frametime | 18–133 ms | 11,6–23,4 ms |
| GPU | 47–63% | 84–100% |
| Tempo de kernel da thread de submissão | 72% | ~2% |

Para diagnosticar em outro jogo, compare `user` e `sys` por thread em `/proc/<pid>/task/*/stat`. Uma thread com muito `sys` e com `/proc/<pid>/task/<tid>/syscall` apontando para o ioctl `0xc0186444` é esse caso.

**Notas:**
- Jogos D3D12 (vkd3d-proton) e D3D11 (DXVK) também passam a usar a BAR grande. Se algum piorar, desligue só nele: `VKD3D_CONFIG=no_upload_hvv` (vkd3d-proton).
- O PCIe é 2.0. Escritas da CPU na VRAM passam pelo barramento, então um jogo que *lê* dessa memória pode ficar mais lento. Na prática o ganho supera a perda.
- No RDR2, **async compute no RADV/Polaris derrubou para 16–21 FPS**: deixe desligado.
- Só foi testado nesta máquina (FX-6300 + M5A78L-M/USB3 + RX 580). Em outras placas com CPU família 15h deve funcionar igual, mas depende do BIOS e dos dispositivos da placa.

#### Em quais processadores funciona

**Só na AMD família 15h.** O kernel aplica esse ajuste apenas a estes modelos; nos outros, o parâmetro não cria a janela:

| Processador | Funciona? |
|---|---|
| FX (Bulldozer e Piledriver) | Sim |
| APUs Trinity e Richland | Sim |
| APUs Kaveri, Carrizo e Stoney Ridge | Sim |
| Phenom II e Athlon II (família 10h) | **Não** |
| Ryzen | Não se aplica: use a opção "Resizable BAR" do BIOS |
| Intel (qualquer um) | **Não** |

"Sim" quer dizer que o kernel cobre o modelo, não que foi testado aqui. Para conferir o seu, a família tem que ser **21** (15h em decimal):

```
$ lscpu | grep -i "cpu family"
CPU family:               21
```

A placa de vídeo também precisa aceitar BAR maior (`resource0_resize`, acima).

#### Antes de usar

- **É um hack.** A documentação do kernel chama a janela de "slightly risky", porque ela pode conflitar com dispositivos que o BIOS não declarou, e marca o kernel como *tainted*.
- **Está em uso aqui só desde 23/12/2026.** Ainda não há histórico longo de estabilidade.
- **Teste por um boot só:** na tela do GRUB, aperte `e`, acrescente `pci=big_root_window` no fim da linha `linux` e inicie com `Ctrl+X`. Se travar, basta reiniciar. Só depois grave em `/etc/default/grub`.
- **O ganho depende do jogo.** O RDR2 dobrou porque estava sufocado nos 256 MB; outros podem não ganhar nada ou até piorar.

### Prioridade de VRAM para o jogo (cgroup dmem, opcional)

Quando a VRAM enche, o driver precisa mandar algo para a RAM, e pode escolher justamente os dados do jogo, o que causa engasgos. O cgroup `dmem` do kernel permite que o programa em foco mantenha a VRAM dele. **Só faz diferença com a VRAM cheia**; com folga, o FPS não muda. Não medi o ganho neste PC.

| Peça | O que faz |
|---|---|
| [`kernel/dmem.myfrag`](kernel/dmem.myfrag) | `CONFIG_CGROUP_DMEM=y`. **Os kernels padrão do Void (6.18 e 7.3) vêm com isso desligado**, então precisa de um kernel próprio. Para conferir o seu: `ls /sys/fs/cgroup/dmem.capacity` |
| [dmemcg-booster](https://github.com/Nitrux/dmemcg-booster) (fork da Nitrux do [original da Valve](https://gitlab.steamos.cloud/holo/dmemcg-booster), MIT) | serviço que protege a VRAM do programa em foco. Não está incluído aqui: compile do código-fonte |
| [`vram/dmemcg-x11-agent`](vram/dmemcg-x11-agent) | avisa ao serviço qual janela está em foco, uma vez por segundo. **Só em X11** |

```sh
# 1. compila o serviço (mesma versão usada aqui)
sudo xbps-install -S git cargo pkg-config dbus-devel xdotool
git clone https://github.com/Nitrux/dmemcg-booster
cd dmemcg-booster
git checkout c27232059474d895743d60b32e78187f136ef2de
cargo build --release --locked
sudo install -m 755 target/release/dmemcg-booster /usr/local/bin/

# 2. instala o agente, a configuração e o serviço (supõe as duas pastas lado a lado)
cd ../fx6300-legacy-pc/vram
sudo install -m 755 dmemcg-x11-agent /usr/local/bin/
sudo install -D -m 644 00-global.conf /etc/dmemcg-booster/00-global.conf
sudo install -D -m 755 runit/dmemcg-booster/run /etc/sv/dmemcg-booster/run
sudo ln -s /etc/sv/dmemcg-booster /var/service/
install -D -m 644 dmemcg-x11-agent.desktop ~/.config/autostart/dmemcg-x11-agent.desktop
```

Saia da sessão e entre de novo. Com um jogo em foco, isto deve mostrar sua placa e um número acima de 0:

```sh
grep -H . /sys/fs/cgroup/dmemcg-booster.focused/dmem.low
```

Para desfazer:

```sh
sudo rm /var/service/dmemcg-booster
rm ~/.config/autostart/dmemcg-x11-agent.desktop
```

- A prioridade vai para o que estiver em foco, inclusive o navegador. Para limitar a alguns programas, veja a [wiki da Nitrux](https://github.com/Nitrux/dmemcg-booster/wiki).
- Há relatos de engasgos **causados** pelo dmemcg-booster. Se os seus jogos piorarem, desfaça.
- O `fx-tune.sh` não instala isto, porque não teria efeito no kernel padrão.

### Patch de driver (opcional)

O kernel usa um patch próprio no amdgpu (`userptr` fast path), publicado em [deadlynch/phenom-kernel-patches](https://github.com/deadlynch/phenom-kernel-patches). Ele **enfraquece uma checagem de segurança**: leia as ressalvas antes de usar.

---

## Kernel (linux-tkg)

Compilado com [linux-tkg](https://github.com/Frogging-Family/linux-tkg). Arquivos em [`kernel/`](kernel/):

| Arquivo | Conteúdo |
|---|---|
| [`customization.cfg`](kernel/customization.cfg) | Config do tkg |
| [`fx6300.myfrag`](kernel/fx6300.myfrag) | Só fornecedor AMD, sem Intel/pstate/SGX/TDX, acpi-cpufreq + CPB, k10temp/fam15h_power/it87, NTSYNC, qdiscs fq_codel/fq/cake, sem cmdline embutida |
| [`extras.myfrag`](kernel/extras.myfrag) | Controles (Steam, genéricos, BT HID), tethering USB, binfmt_misc etc. |
| [`dmem.myfrag`](kernel/dmem.myfrag) | `CONFIG_CGROUP_DMEM` |
| [`fx6300-modprobed.db`](kernel/fx6300-modprobed.db) | 233 módulos: o kernel sai com ~300 módulos em vez de ~5.400 |

> ⚠️ **Não compile com esta lista de módulos em outro PC.** Ela só tem os drivers desta máquina: na sua, pode faltar rede, som ou até o disco. Gere a sua com o [modprobed-db](https://github.com/graysky2/modprobed-db) ou use `_modprobeddb="false"`. Mantenha sempre o kernel padrão do Void instalado como reserva.

Principais escolhas do `customization.cfg`:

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
_user_patches="true"      # patch do amdgpu em linux73-tkg-userpatches/
_config_fragments="true"  # *.myfrag
```

O linux-tkg também muda alguns padrões que você não terá num kernel comum: `vm.vfs_cache_pressure=50`, `vm.page-cluster=0` e um `vm.max_map_count` bem alto. O `fx-tune.sh` aplica os dois primeiros e sobe o `max_map_count` para 1048576.

Build: ~43 min no próprio FX (6 threads).

### Instalando no Void

O `install.sh` do tkg (distro "Generic") não instala no Void, que não tem `installkernel`. Instalação manual:

```sh
K=7.3.10-tkg-eevdf-llvm
sudo make modules_install LLVM=1 INSTALL_MOD_STRIP=1
sudo cp arch/x86/boot/bzImage /boot/vmlinuz-$K
sudo cp System.map /boot/System.map-$K
sudo cp .config /boot/config-$K
cd /    # os hooks do Void usam caminho relativo: precisa estar na raiz
sudo /etc/kernel.d/post-install/20-initramfs linux $K
sudo /etc/kernel.d/post-install/50-grub linux $K
```

Com [`system/dracut/10-hostonly.conf`](system/dracut/10-hostonly.conf), o initramfs fica com ~98 módulos. Mantenha o kernel anterior no GRUB como fallback.

### Linha de comando

[`system/grub-cmdline.txt`](system/grub-cmdline.txt):

```
amdgpu.ppfeaturemask=0xffffffff amdgpu.vm_size=512 pci=big_root_window mitigations=off loglevel=4
processor.max_cstate=1 nowatchdog nmi_watchdog=0 tsc=reliable transparent_hugepage=always ahci.mobile_lpm_policy=1
```

| Parâmetro | Motivo |
|---|---|
| `mitigations=off` | desliga as proteções contra falhas da CPU. Mais rápido em algumas tarefas, **menos seguro**: não use num PC de banco ou trabalho |
| `nowatchdog nmi_watchdog=0` | desliga os detectores de travamento do kernel |
| `tsc=reliable` | confia no relógio da CPU sem conferir. Só use se o `current_clocksource` já for `tsc` |
| `transparent_hugepage=always` | usa páginas grandes de memória sempre que possível |
| `ahci.mobile_lpm_policy=1` | mantém o link SATA em potência máxima |

Os outros estão explicados nas seções de [CPU](#bios-e-overclock-da-cpu) e [GPU](#gpu-rx-580).

---

## Mesa recompilado para bdver2

Recompilado no [void-packages](https://github.com/void-linux/void-packages) com:

- `common/build-profiles/x86_64.sh`: `XBPS_TARGET_CFLAGS="-march=bdver2 -mtune=bdver2"`
- `etc/conf`: `XBPS_CFLAGS="-O3 -pipe"`, `XBPS_MAKEJOBS=6`
- Template atualizado para 26.3.1, sem `anti-lag` e `virtio`/venus

Patch completo: [`mesa/void-packages-bdver2-mesa-26.3.1.patch`](mesa/void-packages-bdver2-mesa-26.3.1.patch).

Depois de instalar, **segure os pacotes** (`xbps-pkgdb -m hold mesa ...`), senão o próximo `xbps-install -Su` volta para a versão genérica. Atualize a pilha gráfica inteira junta (mesa, mesa-vaapi, libgbm...) para manter o encode por hardware funcionando.

Só os pacotes de 64 bits foram recompilados. Os de 32 bits são os genéricos do Void (26.2.7), então jogos de 32 bits não usam este Mesa.

---

## Ajustes do sistema

### CPU e escalonador

- **Governor `ondemand` agressivo** no dia a dia (up_threshold 63, sampling_down_factor 5): sobe de 1,4 a 4,2 GHz em ~5 ms.
- **GameMode** troca para `performance` + GPU em `high` enquanto o jogo roda: [`system/gamemode.ini`](system/gamemode.ini). `pin_cores=no` / `park_cores=no` para não mexer na afinidade das threads. O usuário precisa estar no grupo `gamemode`.
- [`system/runit/cpu-governor`](system/runit/cpu-governor/run): aplica o governor depois que o `acpi_cpufreq` carrega. Ele também **desliga o C1 enquanto roda um processo `totk*` ou `savagewind*`**: os núcleos ociosos ficam girando em 100%, o que reduz a latência, mas esquenta a CPU e o VRM. Remova essa parte se não quiser. O `fx-tune.sh` não instala este serviço.
- `kernel.sched_autogroup_enabled = 0`: [`90-gaming.conf`](system/sysctl.d/90-gaming.conf).

### Interrupções longe do jogo

[`system/runit/irq-affinity`](system/runit/irq-affinity/run) manda GPU, rede, SATA, áudio e USB para **CPU4-5** (módulo 3) e deixa os módulos 1-2 (CPU0-3) livres para o jogo. Não instale `irqbalance`: ele desfaz isso.

### Memória e disco

- **zram 12 GB lz4** com prioridade 100: [`system/runit/zram`](system/runit/zram/run)
- `vm.swappiness = 150` (com zram), `dirty_bytes` 1 GB / `dirty_background_bytes` 256 MB: [`95-fx6300.conf`](system/sysctl.d/95-fx6300.conf)
- **THP `always`**
- SSD em **mq-deadline**: [`60-ioschedulers.rules`](system/udev/60-ioschedulers.rules)
- btrfs `noatime,compress=zstd:1,ssd,discard=async,space_cache=v2`

### Rede

- BBR + fq_codel: [`60-rede.conf`](system/sysctl.d/60-rede.conf). O fq_codel precisa estar no kernel (está no `fx6300.myfrag`).
- **EEE desligado** na RTL8168f pela regra udev [`70-enp3s0-eee-off.rules`](system/udev/70-enp3s0-eee-off.rules) e pelo dispatcher do NetworkManager [`90-enp3s0-eee-off`](system/networkmanager/90-enp3s0-eee-off), porque o r8169 religa o EEE a cada link up.

### Diversos

- Monitor que não anuncia 1080p no EDID → modeline em [`system/xorg/10-monitor.conf`](system/xorg/10-monitor.conf) (vale para LightDM e sessão).
- Sem ferramentas de tuning automático rodando em segundo plano (CoreCtrl e similares): o GameMode cuida de CPU e GPU durante o jogo.

---

## Estrutura do repositório

```
fx-tune.sh                   configuração interativa para o Void Linux
tests/                       testam o script num sistema falso, sem tocar no PC
REBAR.en.md                  guia do Resizable BAR em inglês
kernel/
  customization.cfg          config do linux-tkg
  fx6300.myfrag              fragmento de config: AMD-only, sensores, qdiscs
  extras.myfrag              controles, tethering, diversos
  dmem.myfrag                cgroup dmem (prioridade de VRAM)
  fx6300-modprobed.db        lista de módulos (modprobed-db)
mesa/
  void-packages-bdver2-mesa-26.3.1.patch
vram/                        agente de foco e serviço para o dmemcg-booster
gpu/
  rx580-oc                   OC da RX 580 via sysfs, com limites
system/
  grub-cmdline.txt
  gamemode.ini               ~/.config/gamemode.ini
  sysctl.d/                  /etc/sysctl.d/
  udev/                      /etc/udev/rules.d/
  runit/                     /etc/sv/<serviço>/run (ln -s /etc/sv/<serviço> /var/service/)
  dracut/                    /etc/dracut.conf.d/
  networkmanager/            /etc/NetworkManager/dispatcher.d/
  xorg/                      /etc/X11/xorg.conf.d/
```

Nomes de interface (`enp3s0`) e limites do `rx580-oc` são **desta** máquina: ajuste para a sua antes de usar.
