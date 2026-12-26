#!/bin/bash
# Sistema falso usado pelos testes / fake system used by the tests
set -u
D=$(cd "$(dirname "$0")/.." && pwd); T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
F=0; is() { if eval "$2"; then echo "ok    $1"; else echo "FALHA $1"; F=1; fi; }
mkdir "$T/bin"
# pacotes ausentes ficam em $T/missing; id e xbps nao consultam o PC / missing packages are listed in $T/missing
cat >"$T/bin/xbps-query" <<'X'
#!/bin/sh
case "$1" in -*) exit 0 ;; esac
! grep -qxF -- "$1" "$FX_ROOT/../missing" 2>/dev/null
X
printf '#!/bin/sh\necho "${FX_ARCH:-x86_64}"\n' >"$T/bin/xbps-uhelper"
printf '#!/bin/sh\n[ "$1" = -nG ] && { echo "wheel ${FX_GROUPS-video}"; exit; }\nexec /usr/bin/id "$@"\n' >"$T/bin/id"
for c in usermod gpasswd groupadd modprobe sysctl udevadm chown; do printf '#!/bin/sh\necho "%s $*" >>"$FX_ROOT/../calls"\n' $c >"$T/bin/$c"; done
cat >"$T/bin/xbps-install" <<'X'
#!/bin/sh
[ "$1" = -nuM ] && { cat "$FX_ROOT/../updates" 2>/dev/null; exit 0; }
echo "xbps-install $*" >>"$FX_ROOT/../calls"
[ ! -e "$FX_ROOT/../netfail" ] || exit 1
for p; do [ -f "$FX_ROOT/../missing" ] && sed -i "/^$p\$/d" "$FX_ROOT/../missing"; done; exit 0
X
cat >"$T/bin/grub-mkconfig" <<'X'
#!/bin/bash
[ ! -e "$FX_ROOT/../grubfail" ] || exit 1
. "$FX_ROOT/etc/default/grub"
{ printf "set timeout=%s\nmenuentry 'Void GNU/Linux' --class void \$menuentry_id_option 'gnulinux-simple-x' {\n\tsearch --fs-uuid x\n\tlinux\t/boot/vmlinuz-6.18 root=UUID=x ro %s\n\tinitrd\t/boot/initramfs-6.18.img\n}\nsubmenu 'Advanced' {\n\tmenuentry 'old' {\n\t\tlinux /boot/old\n\t}\n}\n" "$GRUB_TIMEOUT" "$GRUB_CMDLINE_LINUX_DEFAULT"
  for f in "$FX_ROOT"/etc/grub.d/*; do [ -x "$f" ] && "$f"; done; } >"$2"; exit 0
X
chmod +x "$T/bin/"*
export PATH="$T/bin:$PATH" FX_ROOT="$T/r"; unset SUDO_USER DOAS_USER
new() { # ncpu family flags ram_kb gpu
    rm -rf "$T/r" "$T/calls" "$T/grubfail" "$T/missing" "$T/updates" "$T/netfail"; local r=$T/r i g=$T/r/sys/class/drm/card1/device
    mkdir -p $r/{etc/{default,grub.d,sv},boot/grub,var/{service,lib},proc/sys/{vm,kernel,net/{ipv4,core}},usr/local/sbin,sys/bus/pci/devices/0000:00:18.1,sys/class/dmi/id} "$g"
    mkdir -p $r/usr/share/xsessions $r/sys/bus/pci/devices/0000:01:00.0; touch $r/usr/share/xsessions/xfce.desktop
    echo 0x1002 >$r/sys/bus/pci/devices/0000:01:00.0/vendor; echo 0x030000 >$r/sys/bus/pci/devices/0000:01:00.0/class
    echo 'ID="void"' >$r/etc/os-release
    for i in $(seq 0 $(($1-1))); do printf 'processor\t: %s\ncpu family\t: %s\nmodel name\t: AMD FX(tm)-8350\nflags\t\t: %s\n\n' $i $2 "$3"; done >$r/proc/cpuinfo
    echo "MemTotal: $4 kB" >$r/proc/meminfo; echo Filename >$r/proc/swaps; echo 'root=UUID=x ro loglevel=4' >$r/proc/cmdline
    for i in swappiness page-cluster dirty_bytes dirty_background_bytes vfs_cache_pressure; do echo 0 >$r/proc/sys/vm/$i; done
    echo cubic >$r/proc/sys/net/ipv4/tcp_congestion_control; echo pfifo_fast >$r/proc/sys/net/core/default_qdisc
    echo 65530 >$r/proc/sys/vm/max_map_count; echo 1 >$r/proc/sys/kernel/sched_autogroup_enabled; echo 'cubic bbr' >$r/proc/sys/net/ipv4/tcp_available_congestion_control
    echo 0x1022 >$r/sys/bus/pci/devices/0000:00:18.1/vendor; echo 0x1601 >$r/sys/bus/pci/devices/0000:00:18.1/device
    echo $5 >"$g/device"; echo 8589934592 >"$g/mem_info_vram_total"; echo 268435456 >"$g/mem_info_vis_vram_total"; echo 0000000000003f00 >"$g/resource0_resize"
    printf 'GRUB_DEFAULT=0\nGRUB_TIMEOUT=0\nGRUB_CMDLINE_LINUX_DEFAULT="loglevel=4 pci=noaer"\n' >$r/etc/default/grub
    grub-mkconfig -o $r/boot/grub/grub.cfg; chmod 600 $r/boot/grub/grub.cfg
}
fx() { local in=$1; shift; printf "$in" | bash "$D/fx-tune.sh" --lang pt "$@" 2>&1; }
snap() { (cd "$T/r" && find . \( -type f -o -type l \) ! -path './var/lib/*' ! -name 'grub.cfg.fx-old' | sort | while read -r f; do echo "$f $(stat -c %a "$f") $(readlink "$f" || md5sum <"$f")"; done); }
FL='fpu fma tbm'; U=$T/r$(getent passwd "$(id -un)" | cut -d: -f6)/.config/gamemode.ini

