# FX Void: um sistema de jogos para PCs AMD FX

*[English version](README.md)*

Uma imagem de Linux que transforma um PC AMD FX antigo em uma máquina de jogos já configurada. Instale, entre e jogue. **Não precisa entender de Linux.**

> ⚠️ **Versão beta: [baixe aqui](https://github.com/deadlynch/fx6300-legacy-pc/releases).** A instalação só foi testada em máquina virtual. O kernel para FX ligou em um FX-6300 com RX 580, com o Resizable BAR ativo, mas ainda não foi testado com jogos.

Baseado no [Void Linux](https://voidlinux.org) com a área de trabalho XFCE. **Não oficial**: sem vínculo com o projeto Void Linux.

## Funciona no meu PC?

| Você precisa de | |
|---|---|
| **Processador** | AMD FX (do FX-4100 ao FX-9590) |
| **Placa de vídeo** | AMD, com suporte a Resizable BAR. O ajuste só foi testado na RX 580 |
| **Disco** | 25 GB ou mais. Cada disco escolhido **será totalmente apagado** |
| **Pendrive** | 4 GB ou mais, que também será apagado |
| **Internet** | Para baixar Steam, Heroic e Discord no primeiro uso |

**Só AMD, de ponta a ponta.** O driver aberto da AMD é o que torna estes ajustes possíveis. NVIDIA e Intel não são suportadas: com uma GT 710, GT 730 ou GT 1030 não haverá ganho, e muitos jogos podem nem abrir. O instalador avisa se a sua placa não for compatível, mas não impede a instalação.

## Leia antes de instalar

- **É só para jogos.** Ele desliga proteções de segurança do processador para ganhar velocidade. Não use para trabalho, banco ou dados sensíveis.
- **Apaga por inteiro cada disco escolhido.** Não há opção de manter o Windows no mesmo disco.
- **Alguns jogos online não rodam no Linux** por causa do anti-cheat, como Valorant e Fortnite.
- **O ganho varia por jogo.** No [PC de referência](docs/reference-pc.pt-BR.md), o Red Dead Redemption 2 foi de 27-32 para cerca de 58 FPS com o Resizable BAR. Esse PC tem overclock e um driver de vídeo mais novo que o da imagem, então o seu resultado pode ser outro. Alguns jogos podem não ganhar nada.

## Como instalar

1. **[Baixe a imagem](https://github.com/deadlynch/fx6300-legacy-pc/releases)** (arquivo `.iso`) **e grave no pendrive** com o [balenaEtcher](https://etcher.balena.io), que funciona no Windows, no Mac e no Linux.
2. **Inicie o PC pelo pendrive.** Ao ligar, aperte a tecla do menu de boot: F8 na ASUS, F12 na Gigabyte, F11 na MSI e na ASRock.
3. **Siga o instalador,** que abre sozinho: idioma, disco, seu nome e uma senha.
4. **Reinicie, retire o pendrive e conecte-se à internet.** Steam, Heroic (Epic e GOG) e Discord são instalados sozinhos.

No primeiro uso, abre a **Central FX**. Ela mostra se o PC está certo, atualiza o sistema e copia um relatório, sem dados pessoais, para você pedir ajuda.

### O PC travou ao ligar?

Reinicie e escolha **Modo seguro** no menu. Ele usa o kernel do Void, sem Resizable BAR e com as proteções do processador ligadas.

### Usando mais de um disco

| Opção | O que faz |
|---|---|
| **Usar como um só** (RAID 0) | Mais espaço e velocidade. Se qualquer disco falhar, **você perde tudo** |
| **Espelhar** (RAID 1) | Guarda tudo em dois discos, com menos espaço. Se um falhar, o PC continua ligando e avisa que é preciso trocar o disco |

Espelhar não é backup: um arquivo apagado some dos dois discos.

## O que vem pronto

| | |
|---|---|
| **Resizable BAR** | O maior ganho: o processador acessa toda a memória da placa, sem precisar de suporte no BIOS. [Como funciona](docs/rebar.pt-BR.md) |
| **Kernel para FX** | linux-tkg 7.3.11 compilado para Piledriver (`bdver2`). Os FX de primeira geração (4100, 6100, 8120, 8150) usam o kernel do Void, porque não têm as instruções necessárias |
| **Memória de vídeo** | O programa em foco tem prioridade quando ela enche. Só com o kernel para FX |
| **Menos engasgos** | Memória comprimida (zram), cache de shaders maior e ajustes de disco, rede e interrupções |
| **Jogos** | Steam, Heroic e Discord, GameMode e contador de FPS: Shift direito + F12 nos jogos da Steam |
| **Emuladores** | Limites do sistema já ajustados para RPCS3, Lutris e Wine, que não vêm instalados |
| **Controles e fones** | Bluetooth e as regras de controles da Steam |
| **Dia a dia** | Firefox, arquivos .zip e .7z, PDF, vídeos, captura de tela (Print Screen) e HDs do Windows |

A tela não apaga nem bloqueia sozinha, para não atrapalhar quem joga com controle.

## Atualizações

O botão **Atualizar o sistema**, na Central FX, atualiza tudo, **menos o kernel para FX**. Ele fica na versão da imagem e não recebe correções de segurança. Também traz um patch no `amdgpu` que [enfraquece uma checagem de segurança](https://github.com/deadlynch/phenom-kernel-patches).

## Para curiosos

- [Como gerar a imagem](iso/README.md)
- [Resizable BAR num FX](docs/rebar.pt-BR.md), para qualquer distribuição
- [O PC de referência](docs/reference-pc.pt-BR.md): hardware, resultados, overclock e parâmetros do kernel
