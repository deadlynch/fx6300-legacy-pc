# PC de referência: FX-6300 + RX 580

*[English version](reference-pc.md)*

> Esta é a máquina onde o projeto é testado. O overclock abaixo e o Mesa próprio **não vêm na ISO**, e os resultados são **deste** PC, medidos antes de a ISO existir. Não copie o overclock: cada chip e placa-mãe é diferente.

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
| Red Dead Redemption 2 (Proton, Vulkan) | 1080p + FSR 2 Qualidade, iluminação/AO/sombras em Alto, texturas Ultra, async compute **off** | 58–60 FPS (era 27–32 antes do [Resizable BAR](rebar.pt-BR.md)) |

Microbenchmarks da plataforma (4,2 GHz):

| Teste | Valor |
|---|---|
| `7z b` (6 threads) | ~21.550 MIPS |
| Latência L3 | ~21 ns |
| Latência RAM | ~62–68 ns |
| memcpy | ~6,2 GB/s |
| Banda VRAM (OpenCL copy, 2000 MHz) | ~195 GB/s |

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

## Parâmetros do kernel

A ISO usa os mesmos parâmetros deste PC:

```
pci=big_root_window mitigations=off loglevel=4 nowatchdog nmi_watchdog=0
transparent_hugepage=always ahci.mobile_lpm_policy=1
amdgpu.vm_size=512 amdgpu.ppfeaturemask=0xffffffff processor.max_cstate=1 tsc=reliable
```

- `amdgpu.vm_size=512` só entra em placas Polaris (RX 400 e 500).
- `ppfeaturemask`, `max_cstate` e `tsc=reliable` só entram junto com o kernel tkg.
- **PC sem overclock?** `processor.max_cstate=1` pode impedir o turbo máximo e gasta mais em repouso. Para tirar, edite `/etc/default/grub` e rode `sudo update-grub`.
- **Travadas ou hora errada?** Tire o `tsc=reliable` do mesmo jeito.
- O modo seguro não usa nenhum deles, só o `loglevel=4`.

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

## Overclock da RX 580 2048SP

| Parâmetro | Valor |
|---|---|
| Núcleo | 1284 MHz (padrão) |
| VRAM | 2000 MHz (padrão 1750) |
| Limite de energia | 140 W (padrão 120 W) |

Precisa de `amdgpu.ppfeaturemask=0xffffffff`, que já vem com o kernel tkg da ISO. O script [`rx580-oc`](../gpu/rx580-oc) tem limites de segurança e só aceita este modelo; [`rx580-oc.run`](../gpu/rx580-oc.run) é o serviço que o aplica ao ligar. No RDR2, deixe **async compute desligado**: ele derruba o FPS nesta placa.
