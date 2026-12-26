# Como gerar a ISO

Para usar o sistema, veja o [README principal](../README.pt-BR.md). Esta página é para quem quer gerar ou alterar a imagem.

```sh
bash iso/build.sh    # resultado em iso/out
```

Precisa de Docker. O contêiner da ISO roda com `--privileged`, ou seja, com acesso equivalente a root. Na primeira vez, o script também compila o kernel com todos os drivers, o que pode levar horas.

| Arquivo | Papel |
|---|---|
| `packages.txt` | Pacotes instalados na imagem |
| `rootfs/` | Arquivos copiados para o sistema |
| `rootfs/usr/bin/fx-instalar` | Janela do instalador |
| `rootfs/usr/bin/fx-instalar-disco` | Grava o sistema: ext4 com um disco, btrfs em RAID 0 ou RAID 1 com vários |
| `rootfs/usr/bin/fx-verifica`, `fx-aviso` | Verificam a placa de vídeo e mostram os avisos |
| `postsetup.sh` | Ajustes finais: serviços, GRUB e sessão |
| `splash.png` | Fundo do menu de boot do pendrive |
| `kernel/` | Compila o linux-tkg e cria o pacote `linux-fx` |
| `dmem/` | Compila o `dmemcg-booster` |

**Dois kernels:** o pendrive e o modo seguro usam o do Void. O sistema instalado usa o `linux-fx`, exceto nos FX sem TBM e FMA3 (primeira geração), em que o instalador o remove.

**Desligar a prioridade de memória de vídeo**, se notar engasgos: `sudo rm /var/service/dmemcg-booster`.
