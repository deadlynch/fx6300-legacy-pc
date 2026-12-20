# FX-6300 Legacy Gaming PC

Um PC AM3+ de 2012 tunado para jogar em 2026 no Linux: **AMD FX-6300 + RX 580 2048SP + Void Linux**, com kernel compilado para Piledriver (`-march=bdver2`), Mesa recompilado, overclock validado com teste de verdade e um sistema enxugado para não roubar ciclo do jogo.

É um projeto de hobby. A ideia não é dizer que um FX compete com um Ryzen. A ideia é mostrar até onde dá para levar um hardware antigo quando cada ajuste é medido, e documentar o que funcionou, o que não funcionou e por quê.

Aqui ficam as informações e as configs de build para quem quiser montar algo parecido.

> ⚠️ Overclock, `mitigations=off` e o patch de driver citado abaixo têm risco. Esta é uma máquina de jogo com um único usuário. Não copie as configs para um servidor ou para uma máquina com dados sensíveis.

---

## Sumário

- [Hardware](#hardware)
- [Resultados](#resultados)
- [BIOS e overclock da CPU](#bios-e-overclock-da-cpu)
- [Memória RAM](#memória-ram)
- [GPU (RX 580)](#gpu-rx-580)
- [Kernel (linux-tkg)](#kernel-linux-tkg)
- [Mesa recompilado para bdver2](#mesa-recompilado-para-bdver2)
- [Ajustes do sistema](#ajustes-do-sistema)
- [O que NÃO deu ganho](#o-que-não-deu-ganho)
- [Lições aprendidas](#lições-aprendidas)
- [Estrutura do repositório](#estrutura-do-repositório)

---

## Hardware

| Componente | Modelo | Observação |
|---|---|---|
| CPU | AMD FX-6300 (Piledriver, 3 módulos / 6 núcleos) | 4,2 GHz fixo (padrão 3,5 / turbo 4,1) |
| Placa-mãe | ASUS M5A78L-M/USB3 (AMD 760G + SB710) | BIOS 2101, VRM fraco, **fans extras no VRM** |
| RAM | 24 GB DDR3 (4+8 / 4+8, dual channel simétrico) | DDR3-1600 9-9-9-24 2T |
| GPU | Radeon RX 580 2048SP (Polaris 20 XL, placa Weikeng) | VRAM Samsung K4G80325FC, 8 GB |
| Armazenamento | 2× Kingston A400 240 GB | btrfs: dados RAID0, metadados RAID1, zstd:1 |
| Rede | Realtek RTL8168f (r8169) | EEE desligado |
| SO | Void Linux (glibc), runit, XFCE, LightDM | |
| Kernel | 7.3.10-tkg-eevdf-llvm | clang + ThinLTO, `-march=bdver2`, 1000 Hz |
| Mesa | 26.3.1 compilado localmente | `-O3 -march=bdver2` |

Antes do FX, a máquina rodava um **Phenom II X6 1100T** (Silent Hill 2 Remake a 60 FPS). O FX-6300 entrou em novembro de 2026 pela instrução: AVX, FMA, SSE4.1/4.2, F16C, que muitos jogos e emuladores novos exigem.

## Resultados

| Jogo | Config | Resultado |
|---|---|---|
| Gears of War: Reloaded (Proton, D3D12) | 1080p, preset alto | 60 FPS |
| Warhammer 40,000: Dawn of War IV (Proton, D3D11/DXVK) | 1080p, tudo em Médio | 60 FPS (Alto estoura VRAM → GTT) |
| Silent Hill 2 Remake (Proton, DX12) | trava em 30 + Lossless Scaling Frame Gen (lsfg-vk) 2× | 60 na tela |

Microbenchmarks da plataforma (4,2 GHz):

| Teste | Valor |
|---|---|
| `7z b` (6 threads) | ~21.550 MIPS |
| Latência L3 | ~21 ns |
| Latência RAM | ~62–68 ns (depende do kit, ver abaixo) |
| memcpy | ~6,2 GB/s |
| Banda VRAM (OpenCL copy, 2000 MHz) | ~195 GB/s (era ~170 em 1750) |

Os gargalos que sobram são os clássicos do FX: **thread principal** (IPC baixo, ~0,9 em jogos emulados/recompilados) e, em jogos modernos, a **GPU** (RX 580 em 100%).

---

## BIOS e overclock da CPU

Configuração final:

| Opção | Valor |
|---|---|
| Multiplicador | 21× (4,2 GHz) |
| CPU Over Voltage | **1,35 V** (nesta placa é a tensão **absoluta**, não um offset) |
| Load-Line Calibration | Auto |
| APM / Turbo Core | Off |
| Cool'n'Quiet | On (ocioso cai para ~1,0 V mesmo com tensão "fixa") |
| CPU-NB | 2000 MHz, VDDNB Auto |
| HyperTransport | 2600 MHz |

Medido em carga: Vcore 1,34–1,38 V, CPU ~47 °C, placa ~49 °C.

### Como chegou nisso

1. **4,0 GHz com Vcore Auto**: 1,284 V, estável.
2. **4,2 GHz com Vcore Auto**: a placa jogou **1,416 V** (57 °C) para ganhar 200 MHz. Na ASUS, o Auto sobe ~0,13 V assim que passa do clock de fábrica. Para OC, use sempre **Vcore manual**.
3. **4,2 GHz @ 1,3125 V**: passou 30 min de `7z b` constante e **travou** fazendo `xbps-install` de 121 pacotes. `MCE CPU 5 Bank 1 (Instruction Cache), UC+PCC`. Carga em **rajadas** (transientes) derruba o que carga constante não derruba.
4. **1,3375 V**: passou 16 min de carga em rajadas (7z, xz, openssl, spin com pausas) e semanas de uso. Até que, horas de Dawn of War IV depois: **mesmo MCE Bank 1, agora no CPU 4**. Cores 4 e 5 são o mesmo módulo, o mais fraco do chip.
5. **1,35 V**: configuração atual.

4,4–4,5 GHz foram descartados de propósito: VRM simples (mesmo com fans) e ganho pequeno frente ao calor e à tensão necessária.

### Por que `processor.max_cstate=1`

Com OC + tensão fixa, deixar a CPU entrar em C2 causou travamento total com a máquina **ociosa** (monitor apagado). Limitar a C1 resolveu. Custo: um pouco mais de calor em repouso.

---

## Memória RAM

Esta foi a parte mais trabalhosa e a que mais ensinou.

- O controlador de memória/NB **deste** FX não segura **CPU-NB 2400** com nenhum kit testado: a BIOS simplesmente **desliga um canal ou um pente** (de 28 GB, só ~20 GB ou até ~4 GB mapeados), sem MCE. Com 2200 @ 1,20 V funciona, mas a latência medida foi **idêntica** à de 2000. OC de NB não rendeu nada mensurável.
- `dmidecode` mostra a velocidade do SPD (ex.: "667 MT/s"), não a real. A frequência real sai do registrador do controlador: `setpci -s 00:18.2 94.l` → bits [4:0] `0x12` = 1600, `0x16` = 1866.
- Kit 4×4 GB em **1866 11-11-11-30 2T 1,60 V** passou 10 min de stress e ficou estável por dias... até gerar **freezes sem MCE** (erro de RAM sem ECC não deixa rastro de MCE).
- O culpado acabou sendo **um pente de 4 GB defeituoso**: o bit **TestFail** (`D18F2x40` bit 2) acendia no DCT1 slot 0. Às vezes a BIOS desligava o pente, às vezes ele passava no teste e travava a máquina depois.

Configuração final: **4+8 / 4+8 = 24 GB simétrico, DDR3-1600 9-9-9-24 2T, timings e tensão Auto.** Com 2 pentes por canal, a spec do FX é 1600. Passar disso com 4 DIMMs misturados não compensou.

Registradores úteis (FX / família 15h, via `setpci -s 00:18.x`):

| Registrador | Para quê |
|---|---|
| `F1x10C` | DctCfgSel: escolhe DCT0/DCT1 (**sempre volte para 0**) |
| `F2x40–4C` | Chip select base: bit 0 = enable, bit 2 = **TestFail** |
| `F2x94` | [4:0] MemClkFreq, bit 20 = 2T |
| `F2x200` | Tras / Trp / Trcd / Tcl |
| `F2x110` | Interleave entre canais |
| `F5x160` | P-state do NB (FID/DID → clock real do NB) |

---

## GPU (RX 580)

### Overclock

- `amdgpu.ppfeaturemask=0xffffffff` no GRUB libera o overdrive.
- **VRAM 1750 → 2000 MHz**: +14% de banda (170 → 195 GB/s), validado com teste de ciclos ocioso↔carga (é na troca de clock que a VRAM no limite trava) e horas de jogo. Em 2150 o teste de banda passou, mas a máquina reiniciou depois com MCE de timeout no barramento do chipset: GPU travada derrubando o HT.
- **Núcleo**: 1320 MHz @ 1150 mV travou a GPU (estado D, só reboot resolveu). Fica no padrão (1284 MHz). Ganho de ~1% não vale a dor de cabeça.
- Aplicado no boot por um serviço runit: [`system/runit/rx580-oc/run`](system/runit/rx580-oc/run) chama [`gpu/rx580-oc`](gpu/rx580-oc), um script com limites (sclk/mclk/power/perf/reset).

### Timings da VRAM (testado, não aplicado)

Com `amdmemtweak` ao vivo (sem gravar VBIOS): melhor resultado deu **+1,4% de copy / +2,5% de gather**, 0 erros. Detalhe importante: com EDC ligado, timing apertado demais aparece como **queda de banda** (retransmissão), não como erro. Ganho real estimado em jogo: ~1%. Não valeu gravar a VBIOS.

### Patch de driver (opcional)

O kernel usa um patch próprio no amdgpu (`userptr` fast path) que está em [deadlynch/phenom-kernel-patches](https://github.com/deadlynch/phenom-kernel-patches). Ele **enfraquece uma checagem de segurança** e foi rejeitado upstream: leia as ressalvas antes de usar.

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

Build: ~43 min no próprio FX (6 threads).

### Instalando no Void

O `install.sh` do tkg (distro "Generic") falha no Void com `Cannot find LILO`: o Void não tem `installkernel`. Instalação manual:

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
amdgpu.ppfeaturemask=0xffffffff mitigations=off loglevel=4 processor.max_cstate=1
nowatchdog nmi_watchdog=0 tsc=reliable transparent_hugepage=always ahci.mobile_lpm_policy=1
```

---

## Mesa recompilado para bdver2

O Mesa do repositório é genérico (x86-64 base, sem FMA). Recompilado no [void-packages](https://github.com/void-linux/void-packages) com:

- `common/build-profiles/x86_64.sh`: `XBPS_TARGET_CFLAGS="-march=bdver2 -mtune=bdver2"`
- `etc/conf`: `XBPS_CFLAGS="-O3 -pipe"`, `XBPS_MAKEJOBS=6`
- Template atualizado para 26.3.1, sem `anti-lag` e `virtio`/venus (dependências que o template ainda não trazia)

Patch completo: [`mesa/void-packages-bdver2-mesa-26.3.1.patch`](mesa/void-packages-bdver2-mesa-26.3.1.patch).

Depois de instalar, **segure os pacotes** (`xbps-pkgdb -m hold mesa ...`), senão o próximo `xbps-install -Su` volta para a versão genérica. E atualize a pilha gráfica inteira junta (mesa, mesa-vaapi, libgbm...): um `mesa-vaapi` de versão diferente deixa symlinks quebrados em `/usr/lib/dri` e o encode por hardware some.

---

## Ajustes do sistema

### CPU e escalonador

- **Governor `ondemand` agressivo** no dia a dia (up_threshold 63, sampling_down_factor 5). Rampa medida de 1,4 a 4,2 GHz: performance 1–2 ms, **ondemand 5–6 ms**, schedutil 3–25 ms. No FX o schedutil é pior: não há frequency invariance.
- **GameMode** troca para `performance` + GPU em `high` só enquanto o jogo roda: [`system/gamemode.ini`](system/gamemode.ini). `pin_cores=no` / `park_cores=no`: o pinning automático do gamemode desfazia afinidade manual. Adicione o usuário ao grupo `gamemode`, senão o polkit nega.
- [`system/runit/cpu-governor`](system/runit/cpu-governor/run): aplica o governor depois que o `acpi_cpufreq` carrega e desliga C1 só para jogos específicos.
- `kernel.sched_autogroup_enabled = 0`: [`90-gaming.conf`](system/sysctl.d/90-gaming.conf).

### Interrupções longe do jogo

[`system/runit/irq-affinity`](system/runit/irq-affinity/run) manda GPU, rede, SATA, áudio e USB para **CPU4-5** (módulo 3) e deixa os módulos 1-2 (CPU0-3) livres. Medido: 0 interrupções em CPU0-3 com download + disco. Não instale `irqbalance`: ele desfaz isso.

### Memória e disco

- **zram 12 GB lz4** com prioridade 100: [`system/runit/zram`](system/runit/zram/run)
- `vm.swappiness = 150` (faz sentido com zram), `dirty_bytes` 1 GB / `dirty_background_bytes` 256 MB: [`95-fx6300.conf`](system/sysctl.d/95-fx6300.conf). Os 30/50% que vinham do patch "glitched" do tkg são exagerados com 24 GB.
- **THP `always`**
- SSD em **mq-deadline** (era bfq): [`60-ioschedulers.rules`](system/udev/60-ioschedulers.rules)
- btrfs `noatime,compress=zstd:1,ssd,discard=async,space_cache=v2`. zstd:3 custava CPU demais no FX.

### Rede

- BBR + fq_codel: [`60-rede.conf`](system/sysctl.d/60-rede.conf). O fq_codel precisa estar no kernel (está no `fx6300.myfrag`; um kernel enxugado pelo modprobed-db não traz).
- **EEE desligado** na RTL8168f. Só a regra udev ([`70-enp3s0-eee-off.rules`](system/udev/70-enp3s0-eee-off.rules)) não basta: o r8169 religa o EEE a cada link up. Por isso também o dispatcher do NetworkManager: [`90-enp3s0-eee-off`](system/networkmanager/90-enp3s0-eee-off).
- SG/TSO ficam desligados (padrão do driver para esse chip, por bugs de hardware).

### Diversos

- Monitor que não anuncia 1080p no EDID → modeline em [`system/xorg/10-monitor.conf`](system/xorg/10-monitor.conf) (vale para LightDM e sessão).
- `MESA_SHADER_CACHE_MAX_SIZE=10G`: menos recompilação de shader entre sessões.
- **CoreCtrl desinstalado**: reaplicava o perfil global a cada poucos segundos e jogava a GPU em AUTO no meio do jogo (VRAM oscilando 400/1000/2000, potência caindo de 90 para 55 W). Era a causa de slowdowns no Gears.

---

## O que NÃO deu ganho

Medido e revertido. Fica registrado para ninguém perder tempo:

| Tentativa | Resultado |
|---|---|
| CPU-NB 2200/2400 | 2400 derruba RAM; 2200 = mesma latência de 2000 |
| RAM 1866 com 4 DIMMs | Pouca latência a menos, instabilidade com pente fraco |
| Núcleo da RX 580 acima de 1284 MHz | +1% teórico, travou em 1320 |
| VRAM acima de 2000 MHz | Reboot por timeout no chipset |
| Timings da VRAM (amdmemtweak) | ~1% |
| Fixar threads do jogo em núcleos (afinidade manual) | IPC 0,925 vs 0,915 (~1%) |
| schedutil | Rampa de frequência pior que ondemand no FX |
| DXVK compilado para bdver2 | Estimativa de 1–3%, manutenção chata, descartado |
| `-force-vulkan` no Dawn of War IV | Build sem Vulkan |

O que **deu** ganho de verdade: VRAM 2000, limitar FPS no que o FX segura + frame generation (lsfg-vk), IRQs fora dos núcleos do jogo, matar o CoreCtrl e cortar processos de fundo.

---

## Lições aprendidas

1. **Teste com carga em rajadas, não só constante.** `7z b` ou Prime95 contínuo não pegam a instabilidade por transiente que um `xbps-install` ou um jogo pegam.
2. **Leia o MCE.** `Bank 1 (Icache) UC+PCC` = Vcore baixo. `Bank 4 (NB)` com endereço de MMIO do southbridge = algo travou no barramento (no caso, a GPU). Freeze **sem** MCE aponta para RAM (sem ECC).
3. **Vcore Auto em placa barata é perigoso.** Sobe muito além do necessário.
4. **A BIOS desligar RAM em silêncio é sinal**: controlador no limite ou pente com defeito. Sempre confira o "Total Memory" depois de qualquer mudança.
5. **Ferramenta de "tuning" automático pode ser o problema** (CoreCtrl).
6. **No FX o gargalo quase sempre é uma thread só.** Travar o FPS onde o processador aguenta e usar frame generation rende mais do que caçar 3% em configuração.
7. **Meça antes e depois, com a mesma cena.** Logs de cenas diferentes não se comparam.

---

## Estrutura do repositório

```
kernel/
  customization.cfg          config do linux-tkg
  fx6300.myfrag              fragmento de config: AMD-only, sensores, qdiscs
  extras.myfrag              controles, tethering, diversos
  dmem.myfrag                cgroup dmem
  fx6300-modprobed.db        lista de módulos (modprobed-db)
mesa/
  void-packages-bdver2-mesa-26.3.1.patch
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

Nomes de interface (`enp3s0`), `card0` e limites do `rx580-oc` são **desta** máquina: ajuste para a sua antes de usar.
