#!/bin/bash
# Gera a ISO em iso/out. Usa Docker com --privileged: o mklive precisa de chroot, mount e loop.
set -euo pipefail
MKLIVE=92e580a
HERE=$(cd "$(dirname "$0")" && pwd)
if [ "${1:-}" != --dentro ]; then
    [ -e "$HERE/dmem/out/dmemcg-booster" ] || bash "$HERE/dmem/build.sh"
    ls "$HERE"/kernel/out/repo/linux-fx-*.xbps >/dev/null 2>&1 || bash "$HERE/kernel/build.sh"
    mkdir -p "$HERE/out"
    docker build -t fx-iso-build -f "$HERE/Containerfile" "$HERE"
    exec docker run --rm --privileged -v "$HERE/..:/src:ro" -v "$HERE/out:/out" -v fx-iso-cache:/cache \
        -e DONO="$(id -u):$(id -g)" fx-iso-build bash /src/iso/build.sh --dentro
fi
git clone -q https://github.com/void-linux/void-mklive /mklive; cd /mklive; git checkout -q $MKLIVE
# copia como root: senao os arquivos sairiam na ISO com o dono do notebook
cp -r /src/iso/rootfs /tmp/rootfs
# prioridade de VRAM para o programa em foco (so funciona com o kernel linux-fx)
install -Dm755 /src/iso/dmem/out/dmemcg-booster /tmp/rootfs/usr/local/bin/dmemcg-booster
install -Dm644 /src/iso/dmem/out/LICENSE /tmp/rootfs/usr/share/licenses/dmemcg-booster/LICENSE
install -Dm755 /src/iso/dmem/dmemcg-x11-agent /tmp/rootfs/usr/local/bin/dmemcg-x11-agent
install -Dm644 /src/iso/dmem/00-global.conf /tmp/rootfs/etc/dmemcg-booster/00-global.conf
install -Dm755 /src/iso/dmem/run /tmp/rootfs/etc/sv/dmemcg-booster/run
install -Dm644 /src/iso/dmem/dmemcg-x11-agent.desktop /tmp/rootfs/etc/xdg/autostart/dmemcg-x11-agent.desktop
sed -i 's|^Exec=.*|Exec=sh -c "[ ! -e /sys/fs/cgroup/dmem.capacity ] \|\| exec /usr/local/bin/dmemcg-x11-agent"|' /tmp/rootfs/etc/xdg/autostart/dmemcg-x11-agent.desktop
chown -R 0:0 /tmp/rootfs; chmod -R u=rwX,go=rX /tmp/rootfs; chmod 755 /tmp/rootfs/etc/sv/*/run /tmp/rootfs/usr/bin/* /tmp/rootfs/etc/grub.d/*
# menus de boot em portugues: normal (com Resizable BAR) e modo seguro
cp /src/iso/isolinux.cfg.in isolinux/isolinux.cfg.in
cp /src/iso/splash.png data/splash.png    # sem o logotipo do Void: o projeto nao e oficial
python3 - <<'PY'
import re
s = open("mklive.sh").read()
novo = '''    write_entries() {
        write_entry "Iniciar / Start" linux "$BOOT_CMDLINE pci=big_root_window"
        write_entry "Modo seguro / Safe mode" seguro "$BOOT_CMDLINE"
    }
'''
s, n = re.subn(r"    write_entries\(\) \{\n.*?\n    \}\n", lambda m: novo, s, flags=re.S)
assert n == 1
open("mklive.sh", "w").write(s)
PY
M=https://repo-default.voidlinux.org/current
./mkiso.sh -a x86_64 -b xfce -r $M/multilib -r $M -r /src/iso/kernel/out/repo -- -g "linux-firmware-nvidia linux-firmware-qualcomm" -c /cache -T "FX Void (unofficial)" -l en_US.UTF-8 -k us \
    -p "$(grep -v '^#' /src/iso/packages.txt | xargs)" -I /tmp/rootfs -x /src/iso/postsetup.sh
for f in void-live-*.iso; do o=fx-void-${f#void-live-}; mv "$f" "/out/$o"; (cd /out && sha256sum "$o" >"$o.sha256"); done
chown "$DONO" /out/*
for f in /out/*.iso; do t=$(stat -c %s "$f"); [ "$t" -lt 2147483648 ] || echo "AVISO: $f tem $t bytes e nao cabe no GitHub Releases (limite: 2 GiB)"; done
