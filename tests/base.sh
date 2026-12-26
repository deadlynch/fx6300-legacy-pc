#!/bin/bash
# Testa o fx-tune.sh num sistema falso; nao altera o PC. / Tests fx-tune.sh on a fake system; doesn't change the PC.
. "$(dirname "$0")/lib.sh"

ALL="void-repo-nonfree void-repo-multilib void-repo-multilib-nonfree mesa-vulkan-radeon mesa-vulkan-radeon-32bit linux-firmware-amd steam"
fresh() { new 8 21 "$FL" 16300000 0x6fdf; printf '%s\n' $ALL >$T/missing; seq 5 >$T/updates; }
echo "== Void recem-instalado"; fresh; export FX_GROUPS=
o=$(fx '' --check); is "diagnostico avisa que falta preparar" 'echo "$o" | grep -q "ainda não preparado"'
o=$(fx '1\ns\n0\n' --dry-run); is "dry-run nao instala" '! grep -q "xbps-install" $T/calls 2>/dev/null'
o=$(fx '1\ns\n0\n')
is "atualiza xbps, depois o sistema, repositorios e programas" '[ "$(grep -n "xbps-install" $T/calls | cut -d" " -f2- | cut -c1-24 | paste -sd,)" = "-Syu xbps,-Syu,-Sy void-repo-nonfree vo,-Sy linux-firmware-amd m" ]'
is "instala Steam e Vulkan 32 bits" 'grep "Sy linux-firmware" $T/calls | grep -q "steam.*mesa-vulkan-radeon-32bit" && [ ! -s $T/missing ]'
is "coloca o usuario no grupo video" 'grep -q "usermod -aG video" $T/calls'
is "para e pede para reiniciar" 'echo "$o" | grep -q "Reinicie o PC agora" && ! echo "$o" | grep -q "2. Memória"'
export FX_GROUPS=video; rm $T/updates; o=$(fx '1\nn\nn\nn\nn\nn\n0\n'); is "depois do reboot segue para os ajustes" 'echo "$o" | grep -q "Já está pronto" && echo "$o" | grep -q "2. Memória"'
echo "== falhas e outros casos"; fresh; touch $T/netfail
o=$(fx '1\ns\n0\n'); is "sem internet: avisa e nao segue" 'echo "$o" | grep -q "instalação falhou" && ! echo "$o" | grep -q "2. Memória" && ! echo "$o" | grep -q "Void preparado\."'
fresh; o=$(fx '1\nn\nn\nn\nn\nn\nn\n0\n'); is "recusar nao instala e segue" '! grep -q "xbps-install" $T/calls 2>/dev/null && echo "$o" | grep -q "2. Memória"'
fresh; o=$(FX_ARCH=x86_64-musl fx '2\n0\ns\n0\n'); is "musl: avisa e nao tenta Steam nem 32 bits" 'echo "$o" | grep -q "musl" && ! grep -qE "steam|32bit|void-repo" $T/calls'
fresh; echo 0x10de >$T/r/sys/bus/pci/devices/0000:01:00.0/vendor; o=$(fx '2\n0\ns\n0\n'); is "NVIDIA: nao instala driver AMD" 'echo "$o" | grep -q "Não achei placa" && ! grep -q "radeon\|firmware-amd" $T/calls && grep -q steam $T/calls'
fresh; rm $T/r/usr/share/xsessions/*; o=$(fx '2\n0\nn\n0\n'); is "sem area de trabalho: avisa" 'echo "$o" | grep -q "não tem área de trabalho"'
echo "== programas extras"; new 8 21 "$FL" 16300000 0x6fdf; printf '%s\n' lutris wine winetricks MangoHud MangoHud-32bit gamescope obs >$T/missing
o=$(fx '2\n6\ns\ns\nn\nn\n0\n'); is "instala so o que foi aceito" 'grep -q "Sy lutris wine winetricks MangoHud MangoHud-32bit *$" $T/calls && [ $(wc -l <$T/missing) = 2 ]'
is "nao pergunta pelo que ja existe" '! echo "$o" | grep -q "Protontricks:"'
is "ensina a usar o MangoHud" 'echo "$o" | grep -q "mangohud gamemoderun"'
printf '%s\n' MangoHud MangoHud-32bit void-repo-multilib >$T/missing; rm $T/calls
o=$(fx '2\n6\ns\n0\n'); is "sem repo 32 bits: so MangoHud 64" 'grep -q "Sy MangoHud *$" $T/calls'
echo obs >$T/missing; touch $T/netfail; o=$(fx '2\n6\ns\n0\n'); is "falha na instalacao: avisa" 'echo "$o" | grep -q "instalação falhou"'
[ $F = 0 ] && echo "TUDO CERTO" || echo "HOUVE FALHA"; exit $F
