#!/bin/bash
# Chamado pelo mklive com o caminho do sistema da ISO
set -eu
R=$1
for s in fx-zram irq-affinity fx-steam dmemcg-booster fx-trim bluetoothd rtkit; do ln -sfn "/etc/sv/$s" "$R/etc/runit/runsvdir/default/$s"; done
rm -f "$R/etc/runit/runsvdir/default/sshd"    # a senha do pendrive e publica
grep -q '^gamemode:' "$R/etc/group" || chroot "$R" groupadd -r gamemode
sed -i 's/_groups="wheel,/_groups="wheel,gamemode,/' "$R/usr/bin/void-installer"
grep -q '_groups="wheel,gamemode,' "$R/usr/bin/void-installer"
# padrao do sistema instalado; o "Modo seguro" do menu inicia sem isto
sed -i 's/^GRUB_CMDLINE_LINUX_DEFAULT=.*/GRUB_CMDLINE_LINUX_DEFAULT="loglevel=4 pci=big_root_window mitigations=off nowatchdog nmi_watchdog=0 transparent_hugepage=always ahci.mobile_lpm_policy=1"/' "$R/etc/default/grub"
grep -q '^GRUB_CMDLINE_LINUX_DEFAULT=.*big_root_window mitigations=off' "$R/etc/default/grub"
# so a sessao normal do XFCE: a de Wayland as vezes era escolhida sozinha e o login caia
rm -f "$R/usr/share/wayland-sessions/xfce-wayland.desktop"
sed -i 's/^\[Seat:\*\]$/[Seat:*]\nuser-session=xfce/' "$R/etc/lightdm/lightdm.conf"
grep -q '^user-session=xfce$' "$R/etc/lightdm/lightdm.conf"
rm -f "$R/etc/xdg/autostart/xfce4-screensaver.desktop"    # nao bloquear a tela durante a instalacao ou o jogo
# tela de login com o mesmo tema e papel de parede
cat >"$R/etc/lightdm/lightdm-gtk-greeter.conf" <<'G'
[greeter]
theme-name=Adwaita-dark
background=/usr/share/backgrounds/xfce/xfce-x.svg
user-background=false
G
