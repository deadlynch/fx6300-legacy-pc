#!/bin/bash
# Compila o linux-tkg com as configs de ../../kernel, mas com TODOS os drivers (base: config do Void).
#   build.sh config    so gera a configuracao
#   build.sh           compila e cria o pacote linux-fx em iso/kernel/out
set -euo pipefail
VERSAO=7.3.11 TKG=b94daa14ec8497b6a6dd0cb7ef6d240e0e73dc23
HERE=$(cd "$(dirname "$0")" && pwd)
if [ "${1:-}" != --dentro ]; then
    mkdir -p "$HERE/out"; docker build -q -t fx-kernel-build "$HERE" -f "$HERE/Containerfile"
    exec docker run --rm -v "$HERE/../..:/src:ro" -v "$HERE/out:/out" -v fx-kernel:/home/fx/k -e DONO="$(id -u):$(id -g)" \
        fx-kernel-build bash /src/iso/kernel/build.sh --dentro "${1:-tudo}"
fi
if [ "$(id -u)" = 0 ]; then
    chown fx: /home/fx/k
    su fx -c "bash /src/iso/kernel/build.sh --dentro $2"
    [ "$2" = config ] || { bash /src/iso/kernel/empacota.sh $VERSAO; }
    cp /home/fx/k/linux-tkg/kernelconfig.new /out/config; chown -R "$DONO" /out; exit
fi
cd /home/fx/k
[ -d linux-tkg ] || git clone -q https://github.com/Frogging-Family/linux-tkg
cd linux-tkg; git fetch -q; git checkout -qf $TKG
rm -rf ./*.myfrag linux73-tkg-userpatches
cp /src/iso/kernel/config/customization.cfg /src/iso/kernel/config/*.myfrag /src/iso/kernel/zz-iso.myfrag .; cp -r /src/iso/kernel/linux73-tkg-userpatches .
curl -sfL https://raw.githubusercontent.com/void-linux/void-packages/master/srcpkgs/linux7.3/files/x86_64-dotconfig -o void.config
s() { sed -i "s|^$1=.*|$1=\"$2\"|" customization.cfg; grep -q "^$1=\"$2\"" customization.cfg; }
s _version v$VERSAO; s _modprobeddb false; s _configfile void.config; s _git_mirror kernel.org; s _EXT_CONFIG_PATH /nao-existe
if [ "$2" = config ]; then ./install.sh config </dev/null; else
    ./install.sh config </dev/null
    bash /src/iso/kernel/confere.sh linux-src-git/.config linux-src-git/Makefile
    cd linux-src-git; ./scripts/config --set-str LOCALVERSION -tkg-eevdf-llvm
    make LLVM=1 LLVM_IAS=1 olddefconfig; make LLVM=1 LLVM_IAS=1 -j"$(nproc)"
    cp .config ../kernelconfig.new
fi
