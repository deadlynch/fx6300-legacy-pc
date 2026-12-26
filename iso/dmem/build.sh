#!/bin/bash
# Compila o dmemcg-booster (MIT) na versao testada no PC de referencia -> iso/dmem/out
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd); mkdir -p "$HERE/out"
docker run --rm -v "$HERE/out:/out" -e DONO="$(id -u):$(id -g)" ghcr.io/void-linux/void-glibc-full:latest sh -euc '
    xbps-install -Syu xbps >/dev/null; xbps-install -yu >/dev/null; xbps-install -y git cargo pkg-config dbus-devel gcc >/dev/null
    git clone -q https://github.com/Nitrux/dmemcg-booster /b; cd /b; git checkout -q c27232059474d895743d60b32e78187f136ef2de
    cargo build --release --locked -j 6; strip target/release/dmemcg-booster
    cp target/release/dmemcg-booster LICENSE* /out/; chown -R $DONO /out'
