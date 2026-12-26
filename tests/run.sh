#!/bin/bash
# Testa o fx-tune.sh num sistema falso; nao altera o PC. / Tests fx-tune.sh on a fake system; doesn't change the PC.
. "$(dirname "$0")/lib.sh"

echo "== FX-8350, 16 GB, RX 580"; new 8 21 "$FL" 16300000 0x6fdf; snap >"$T/antes"
o=$(fx '1\nn\nn\nn\nn\nn\n0\n'); is "responder nao nao altera nada" '[ "$(snap)" = "$(cat $T/antes)" ]'
o=$(fx '1\ns\ns\ns\ns\ns\n0\n' --dry-run); is "dry-run nao altera nada" '[ "$(snap)" = "$(cat $T/antes)" ] && [ ! -e $T/r/var/lib/fx-tune ]'
o=$(fx '1\ns\ns\ns\ns\ns\n0\n')
is "zram com metade da RAM" 'grep -q "size 8G" $T/r/etc/sv/fx-zram/run && [ -L $T/r/var/service/fx-zram ]'
is "sysctl gravado" 'grep -q "swappiness = 150" $T/r/etc/sysctl.d/95-fx-tune.conf && grep -q "= bbr" $T/r/etc/sysctl.d/95-fx-tune.conf'
is "interrupcoes: nucleos 6-7" 'echo "$o" | grep -q "núcleos 6-7. Os outros 6" && [ -L $T/r/var/service/fx-irq ]'
is "servicos com sintaxe valida" 'sh -n $T/r/etc/sv/fx-zram/run && sh -n $T/r/etc/sv/fx-irq/run'
is "gamemode usa a placa certa" 'grep -q "gpu_device=1" "$U"'
is "vm_size no GRUB, mantendo o que havia" 'grep -q "loglevel=4 pci=noaer amdgpu.vm_size=512\"" $T/r/etc/default/grub'
is "ReBAR so na entrada de teste" '! grep -q big_root /etc/hostname $T/r/etc/default/grub && [ $(grep -c big_root_window $T/r/boot/grub/grub.cfg) = 1 ] && sed -n "/^menuentry .FX Tune/,/^}/p" $T/r/boot/grub/grub.cfg | grep -q big_root'
is "boot normal segue primeiro" 'grep -m1 "^menuentry" $T/r/boot/grub/grub.cfg | grep -q "Void GNU"'
is "menu do GRUB visivel" 'grep -q "^GRUB_TIMEOUT=5" $T/r/etc/default/grub'
echo "== reiniciou no teste e funcionou"
echo 'root=UUID=x loglevel=4 pci=noaer amdgpu.vm_size=512 pci=big_root_window' >$T/r/proc/cmdline; echo 8589934592 >$T/r/sys/class/drm/card1/device/mem_info_vis_vram_total
o=$(fx '2\n1\ns\n0\n'); is "vira permanente e remove o teste" 'grep -q "pci=big_root_window\"" $T/r/etc/default/grub && ! grep -q "FX Tune" $T/r/boot/grub/grub.cfg'
o=$(fx '5\ns\n0\n'); is "desfazer volta ao original, byte a byte" 'diff <(snap | grep -v /sys/ | grep -v /proc/) <(grep -v /sys/ $T/antes | grep -v /proc/)'
is "desfazer limpa o registro" '[ ! -s $T/r/var/lib/fx-tune/state ]'

echo "== falhas"; new 8 21 "$FL" 16300000 0x6fdf; snap >"$T/antes"; touch $T/grubfail
o=$(fx '2\n5\ns\n2\n1\ns\n0\n'); is "GRUB recusa: tudo volta" '[ "$(snap)" = "$(cat $T/antes)" ] && echo "$o" | grep -q "GRUB recusou"'
rm $T/grubfail; mkdir -p $T/r/etc/sysctl.d; echo meu >$T/r/etc/sysctl.d/95-fx-tune.conf
o=$(fx '2\n2\ns\n0\n'); is "nao sobrescreve arquivo alheio" '[ "$(cat $T/r/etc/sysctl.d/95-fx-tune.conf)" = meu ]'
o=$(fx '5\ns\n0\n'); is "desfazer nao apaga arquivo alheio" '[ "$(cat $T/r/etc/sysctl.d/95-fx-tune.conf)" = meu ]'
new 8 21 "$FL" 16300000 0x6fdf; o=$(fx '2\n1\ns\n0\n'); echo 'pci=big_root_window' >$T/r/proc/cmdline
o=$(fx '2\n1\n0\n'); is "ReBAR nao pegou: remove o teste" 'echo "$o" | grep -q "não aumentou" && ! grep -q "FX Tune" $T/r/boot/grub/grub.cfg'

echo "== overclock da GPU"; new 8 21 "$FL" 16300000 0x6fdf
o=$(fx '3\n1\n\n0\n'); is "Enter cancela" '! grep -q ppfeature $T/r/etc/default/grub'
o=$(fx '3\n1\nACEITO\n0\n'); is "primeiro so libera o controle" 'grep -q ppfeaturemask $T/r/etc/default/grub && [ ! -e $T/r/usr/local/sbin/rx580-oc ]'
echo OD_MCLK: >$T/r/sys/class/drm/card1/device/pp_od_clk_voltage
o=$(fx '3\n1\n2\n\n0\n'); is "nivel sem ACEITO nao aplica" '[ ! -e $T/r/usr/local/sbin/rx580-oc ]'
printf 'gpu|tested|1875\n' >>$T/r/var/lib/fx-tune/state
o=$(fx '3\n1\ns\n0\n'); is "permanente usa o nivel escolhido" 'grep -q "mclk 1875" $T/r/etc/sv/rx580-oc/run && [ -L $T/r/var/service/rx580-oc ]'
new 8 21 "$FL" 16300000 0x73ff; o=$(fx '3\n1\n2\n5\n0\n'); is "outra GPU: sem overclock e sem vm_size" 'echo "$o" | grep -q "Sua placa é outra" && echo "$o" | grep -q "Só serve para placas Polaris"'

echo "== outros processadores"
new 6 21 "$FL" 8000000 0x6fdf; o=$(fx '2\n4\ns\n2\n2\ns\n0\n'); is "6300: nucleos 4-5" 'echo "$o" | grep -q "núcleos 4-5"'; is "8 GB: zram 4 GB e disco menor" 'grep -q "size 4G" $T/r/etc/sv/fx-zram/run && grep -q "dirty_bytes = 536870912" $T/r/etc/sysctl.d/95-fx-tune.conf'
new 4 21 "$FL" 8000000 0x6fdf; o=$(fx '2\n4\n0\n'); is "4 nucleos: pula interrupcoes" 'echo "$o" | grep -q "6 núcleos ou mais"'
new 8 21 "fpu xop" 8000000 0x6fdf; o=$(fx '' --check); is "Bulldozer: avisa do bdver2" 'echo "$o" | grep -q "NÃO use o kernel"'
new 8 6 "fpu fma" 8000000 0x6fdf; o=$(fx '1\n'); is "Intel: recusa" 'echo "$o" | grep -q "não é um AMD FX" && ! echo "$o" | grep -q "O que você quer"'
new 8 21 "$FL" 8000000 0x6fdf; echo ID=arch >$T/r/etc/os-release; o=$(fx '1\n'); is "outra distro: recusa" 'echo "$o" | grep -q "não é o Void"'
[ $F = 0 ] && echo "TUDO CERTO" || echo "HOUVE FALHA"; exit $F
