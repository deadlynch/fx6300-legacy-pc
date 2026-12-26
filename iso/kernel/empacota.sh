#!/bin/bash
# Transforma o kernel compilado no pacote xbps linux-fx (roda no conteiner, como root)
set -euo pipefail
V=$1 REV=${2:-1}; cd /home/fx/k/linux-tkg/linux-src-git
K=$(make -s LLVM=1 kernelrelease); P=/tmp/pkg; rm -rf $P; mkdir -p $P/boot $P/usr
make -s LLVM=1 INSTALL_MOD_PATH=$P/usr INSTALL_MOD_STRIP=1 modules_install
rm -f "$P/usr/lib/modules/$K/"{build,source}
install -m644 arch/x86/boot/bzImage "$P/boot/vmlinuz-$K"
install -m644 .config "$P/boot/config-$K"; install -m644 System.map "$P/boot/System.map-$K"
# mesmos ganchos do kernel do Void: gera o initramfs e atualiza o menu do GRUB
cat >$P/INSTALL <<E2
#!/bin/sh
[ "\$1" = post ] || exit 0
usr/bin/depmod $K 2>/dev/null || depmod $K
for h in etc/kernel.d/post-install/*; do [ ! -x "\$h" ] || env ROOTDIR=. "\$h" linux-fx $K; done
exit 0
E2
cat >$P/REMOVE <<E2
#!/bin/sh
[ "\$1" = post ] || exit 0
for h in etc/kernel.d/post-remove/*; do [ ! -x "\$h" ] || env ROOTDIR=. "\$h" linux-fx $K; done
rm -rf usr/lib/modules/$K; exit 0
E2
chmod 755 $P/INSTALL $P/REMOVE; chown -R 0:0 $P
mkdir -p /out/repo; cd /out/repo; rm -f linux-fx-*.xbps ./*-repodata
xbps-create -A x86_64 -n "linux-fx-${V}_$REV" -s "Kernel linux-tkg para AMD FX (bdver2)" -l GPL-2.0-only -H https://github.com/deadlynch/fx6300-legacy-pc \
    -D "dracut>=0 kmod>=0" --compression zstd $P
xbps-rindex -a ./*.xbps
echo "$K" >/out/versao; du -sh $P/usr/lib/modules; find $P -name '*.ko*' | wc -l; ls -lh /out/repo
