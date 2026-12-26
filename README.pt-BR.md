# FX Void: um sistema de jogos para PCs AMD FX

*[English version](README.md)*

**Mais desempenho e mais anos de uso para PCs antigos.**

Uma imagem de Linux que transforma um PC AMD FX antigo em uma máquina de jogos já configurada. Instale, entre e jogue. **Não precisa entender de Linux.**

![Área de trabalho com os ícones de Steam, Heroic, Discord, Firefox e Central FX](docs/img/desktop-pt.png)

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

**Só AMD, de ponta a ponta.** O driver aberto da AMD é o que torna estes ajustes possíveis ([entenda por quê](#por-que-só-placas-de-vídeo-amd)). NVIDIA e Intel não são suportadas: com uma GT 710, GT 730 ou GT 1030 não haverá ganho, e muitos jogos podem nem abrir. O instalador avisa se a sua placa não for compatível, mas não impede a instalação.

## Leia antes de instalar

- **É só para jogos.** Ele desliga proteções de segurança do processador para ganhar velocidade. Não use para trabalho, banco ou dados sensíveis.
- **Apaga por inteiro cada disco escolhido.** Não há opção de manter o Windows no mesmo disco.
- **Alguns jogos online não rodam no Linux** por causa do anti-cheat, como Valorant e Fortnite.
- **O ganho varia por jogo.** No [PC de referência](docs/reference-pc.pt-BR.md), o Red Dead Redemption 2 foi de 27-32 para cerca de 58 FPS com o Resizable BAR. Esse PC tem overclock e um driver de vídeo mais novo que o da imagem, então o seu resultado pode ser outro. Alguns jogos podem não ganhar nada.

## Como instalar

1. **[Baixe a imagem](https://github.com/deadlynch/fx6300-legacy-pc/releases)** (arquivo `.iso`) **e grave no pendrive** com um destes programas gratuitos:
   - **[balenaEtcher](https://etcher.balena.io)** (Windows, Mac e Linux), o mais simples: escolha a imagem, escolha o pendrive e clique em **Flash**.
   - **[Rufus](https://rufus.ie/pt_BR/)** (só Windows): escolha o pendrive e a imagem e clique em **Iniciar**. Se ele perguntar o modo de gravação, escolha **Imagem DD**.

   Copiar o arquivo `.iso` para dentro do pendrive não funciona. Depois de gravar, o Windows pode pedir para formatar o pendrive: **clique em Cancelar**.
2. **Inicie o PC pelo pendrive.** Ao ligar, aperte a tecla do menu de boot: F8 na ASUS, F12 na Gigabyte, F11 na MSI e na ASRock.
3. **Siga o instalador,** que abre sozinho: idioma, disco, seu nome e uma senha.
4. **Reinicie, retire o pendrive e conecte-se à internet.** Steam, Heroic (Epic e GOG) e Discord são instalados sozinhos.

![Instalador pedindo para escolher o idioma](docs/img/installer.png)

No primeiro uso, abre a **Central FX**. Ela mostra se o PC está certo, atualiza o sistema e copia um relatório, sem dados pessoais, para você pedir ajuda.

![Central FX com os botões de jogos, a verificação do PC e a manutenção](docs/img/center-pt.png)

*Imagens feitas em uma máquina virtual, que não tem placa AMD. Por isso os dois avisos em vermelho: em um PC compatível, eles ficam verdes.*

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

![Menu de programas](docs/img/menu-pt.png)

A tela não apaga nem bloqueia sozinha, para não atrapalhar quem joga com controle.

## Atualizações

O botão **Atualizar o sistema**, na Central FX, atualiza tudo, **menos o kernel para FX**. Ele fica na versão da imagem e não recebe correções de segurança. Também traz um patch no `amdgpu` que [enfraquece uma checagem de segurança](https://github.com/deadlynch/phenom-kernel-patches).

## Perguntas frequentes

### Por que este projeto existe?

Para **dar mais desempenho e mais anos de uso a hardware antigo**.

Muitos PCs com AMD FX ainda funcionam bem, mas foram deixados de lado. Parte da lentidão nos jogos não vem só da idade: vem de recursos que o hardware tem e que nunca foram ligados. O maior exemplo é o Resizable BAR, que o processador permite, mas o BIOS não oferece.

O objetivo é que mais gente possa jogar com o que já tem, ou com peças usadas e mais acessíveis, sem precisar comprar um PC novo nem entender de Linux. E cada PC que continua em uso é um a menos no lixo.

Ele não faz milagre: um FX não vira um processador atual, e jogos muito pesados continuam pesados. A ideia é tirar dele tudo o que ainda pode dar.

### Por que o Void Linux como base?

- **É leve.** Poucos programas rodam em segundo plano, o que importa em um processador antigo.
- **É atualizado sem trocar de versão.** Kernel e driver de vídeo chegam continuamente, sem reinstalar o sistema a cada ano.
- **É fácil de personalizar.** O Void oferece as ferramentas para montar uma imagem própria, com kernel e pacotes nossos.
- **Já era o sistema do PC de referência.** Os ajustes nasceram e foram medidos nele.

O preço é uma comunidade menor que a do Ubuntu ou do Fedora, com menos tutoriais. Por isso a imagem já vem configurada e traz a Central FX.

### Por que só placas de vídeo AMD?

Porque o projeto depende de um driver aberto, que vem no próprio sistema:

| | AMD | NVIDIA |
|---|---|---|
| **Driver de jogos** | Aberto: `amdgpu` no kernel e Mesa | Fechado. Nas placas mais novas, só a parte do kernel é aberta |
| **Instalação** | Já vem no sistema | À parte. Precisa ser compilado para cada kernel, inclusive o nosso |
| **Placas antigas** | Continuam no mesmo driver | Dependem de versões antigas do driver, que a NVIDIA deixa de atualizar |
| **Resizable BAR sem ajuda do BIOS** | O driver amplia o acesso à memória sozinho | O driver aberto da comunidade (nouveau) não faz isso, e o oficial não foi testado aqui |
| **Corrigir ou ajustar** | Podemos ler, medir e alterar o código | Só a NVIDIA pode mudar a parte fechada |

Não é uma crítica às placas NVIDIA: elas funcionam no Linux, mas os ajustes desta imagem não foram feitos para elas. Mesmo na AMD, o firmware da placa é fechado.

### Vai ter versão para NVIDIA? E Intel Arc?

**NVIDIA:** talvez no futuro, como uma imagem separada. Não há data. **Intel Arc:** o driver também é aberto, mas não temos uma placa para testar, e a imagem não inclui o driver Vulkan dela.

### Por que a placa precisa ter Resizable BAR?

Porque esse é o maior ganho do projeto. Sem ele, o processador enxerga só **256 MB** da memória da placa por vez. Quando um jogo precisa de mais, o FX gasta tempo movendo dados em vez de rodar o jogo. Com ele, o acesso é à memória inteira.

O BIOS das placas-mãe AM3+ não costuma ter essa opção. Aqui o kernel abre o caminho no processador, e o driver da AMD faz o resto. [Detalhes técnicos](docs/rebar.pt-BR.md).

### Quais placas servem? Precisa ser da linha RX?

O que vale é a placa **oferecer o recurso**, e não o nome. O instalador verifica isso no seu PC e avisa.

| Placa | Situação |
|---|---|
| **RX 580** | Testada, com os 8 GB acessíveis |
| **Outras RX (400, 500, Vega, 5000 e mais novas)** | Devem funcionar, mas não foram testadas |
| **RX 6400 e RX 6500 XT** | Não recomendadas: usam só 4 vias PCIe, e as placas-mãe dos FX são PCIe 2.0 ou mais antigas |
| **R7, R9 e HD** | Varia por modelo. O instalador diz se a sua serve |

Testou outra placa? [Conte para nós](https://github.com/deadlynch/fx6300-legacy-pc/issues/new/choose).

### E se a minha placa não tiver Resizable BAR?

O sistema instala mesmo assim, mas sem o ganho principal. Se a placa for AMD, os outros ajustes continuam valendo.

### Por que alguns FX usam outro kernel?

O kernel para FX usa instruções que só existem a partir do Piledriver, como no FX-6300 e no FX-8350. Os Bulldozer, como o FX-6100 e o FX-8150, não conseguem iniciá-lo, então o instalador usa o kernel do Void. Eles **também têm Resizable BAR** e os outros ajustes, menos a prioridade de memória de vídeo.

### Funciona em Ryzen, Phenom II ou Intel?

Não é o objetivo. O truque do Resizable BAR só existe nos processadores AMD da família dos FX. Em um Ryzen, basta ligar a opção no BIOS.

### Vai ter versão para outras plataformas, como Intel e Ryzen?

Talvez. Depende dos resultados com os FX e da proporção que o projeto tomar. Não há data nem promessa: o foco agora é fazer a versão para FX funcionar bem.

Cada plataforma precisaria de kernel, ajustes e testes próprios, em PCs reais. Se você quer uma versão para o seu, [conte qual é o seu PC](https://github.com/deadlynch/fx6300-legacy-pc/issues/new/choose) e se pode ajudar a testar.

### Por que desligar as proteções do processador?

As proteções contra falhas como a Spectre custam desempenho, e isso pesa mais em um processador antigo. Desligá-las é uma troca: mais velocidade, menos segurança. Por isso a imagem é só para jogos. O **Modo seguro** mantém as proteções ligadas.

### É mais rápido que o Windows?

Não medimos, então não prometemos. A nossa comparação é no próprio Linux, com e sem o Resizable BAR.

### A imagem faz overclock?

Não. Ela só deixa o ajuste da placa liberado para quem quiser usar. O overclock do [PC de referência](docs/reference-pc.pt-BR.md) não vem nela.

### Posso manter o Windows?

Só em outro disco. O instalador apaga por inteiro os discos escolhidos e não mexe nos demais. Para trocar de sistema, use o menu de boot da placa-mãe.

### Já uso outro Linux. Preciso reinstalar?

Não. O ajuste principal funciona em outras distribuições: siga o [guia do Resizable BAR](docs/rebar.pt-BR.md).

## Para curiosos

- [Como gerar a imagem](iso/README.md)
- [Resizable BAR num FX](docs/rebar.pt-BR.md), para qualquer distribuição
- [O PC de referência](docs/reference-pc.pt-BR.md): hardware, resultados, overclock e parâmetros do kernel
