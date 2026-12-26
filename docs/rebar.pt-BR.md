# Resizable BAR num FX (sem suporte no BIOS)

*[English version](rebar.md)*

> **Usa a ISO do FX Void?** Já vem ligado. Esta página é para quem usa outra distribuição ou quer entender como funciona.

**É o ajuste de maior impacto do projeto.** O BIOS da M5A78L-M não tem "Above 4G Decoding" nem "Resizable BAR", então a RX 580 só expõe **256 MB** da VRAM para a CPU. O controlador de memória do FX (família 15h, `1022:1601`) consegue rotear uma janela de 64 bits, mas o BIOS nunca configura isso.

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

## Em quais processadores funciona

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

## Antes de usar

- **É um hack.** A documentação do kernel chama a janela de "slightly risky", porque ela pode conflitar com dispositivos que o BIOS não declarou, e marca o kernel como *tainted*.
- **Está em uso aqui só desde 23/12/2026.** Ainda não há histórico longo de estabilidade.
- **Teste por um boot só:** na tela do GRUB, aperte `e`, acrescente `pci=big_root_window` no fim da linha `linux` e inicie com `Ctrl+X`. Se travar, basta reiniciar. Só depois grave em `/etc/default/grub`.
- **O ganho depende do jogo.** O RDR2 dobrou porque estava sufocado nos 256 MB; outros podem não ganhar nada ou até piorar.
