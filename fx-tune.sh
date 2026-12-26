#!/bin/bash
# fx-tune: ajustes para AMD FX (Piledriver) no Void Linux, passo a passo.
# fx-tune: step-by-step tuning for AMD FX (Piledriver) on Void Linux.
#
#   bash fx-tune.sh              menu
#   bash fx-tune.sh --check      so mostra o diagnostico / diagnosis only
#   bash fx-tune.sh --dry-run    menu sem alterar nada / menu, changes nothing
#   bash fx-tune.sh --undo       desfaz tudo / undo everything
#   --lang pt|en                 idioma / language
set -u
export PATH="$PATH:/usr/sbin:/sbin"

R=${FX_ROOT:-}          # prefixo usado so pelos testes / only used by the tests
HERE=$(cd "$(dirname "$0")" && pwd)
STATE_DIR=$R/var/lib/fx-tune
STATE=$STATE_DIR/state
GRUB=$R/etc/default/grub
CFG=$R/boot/grub/grub.cfg
TEST_ENTRY=$R/etc/grub.d/42_fx_tune_test
DRY=0 MODE=menu REBOOT=0
case "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" in pt*) L=pt ;; *) L=en ;; esac
ARGS=("$@")
while [ $# -gt 0 ]; do
    case "$1" in
        --check) MODE=check ;;
        --dry-run) DRY=1 ;;
        --undo) MODE=undo ;;
        --lang) shift; case "${1:-}" in pt|en) L=$1 ;; *) echo "--lang pt|en" >&2; exit 2 ;; esac ;;
        *) sed -n '2,10s/^# \{0,1\}//p' "$0"; exit 2 ;;
    esac
    shift
done

# ---------- conversa / talking ----------
t() { if [ $L = pt ]; then printf '%s\n' "$1"; else printf '%s\n' "$2"; fi; }
if [ -t 1 ]; then B=$'\e[1m' G=$'\e[32m' Y=$'\e[33m' E=$'\e[31m' N=$'\e[0m'; else B= G= Y= E= N=; fi
title() { printf '\n%s== %s ==%s\n' "$B" "$(t "$1" "$2")" "$N"; }
ok()    { printf '%s[ok]%s %s\n' "$G" "$N" "$(t "$1" "$2")"; }
warn()  { printf '%s[!]%s %s\n' "$Y" "$N" "$(t "$1" "$2")"; }
err()   { printf '%s[x]%s %s\n' "$E" "$N" "$(t "$1" "$2")"; }
ask() { # ask pt en -> 0 = sim/yes. Enter = nao/no
    local a
    while :; do
        printf '%s ' "$(t "$1 [s/N]" "$2 [y/N]")"
        read -r a || { echo; return 1; }
        case "$a" in [sSyY]|[sS]im|SIM|[yY]es) return 0 ;; ''|[nN]|[nN]ao|[nN]ão|[nN]o) return 1 ;; esac
    done
}
ask_word() { # exige digitar a palavra / requires typing the word
    local a w; w=$(t ACEITO ACCEPT)
    printf '%s ' "$(t "Para continuar, digite $w (ou só Enter para cancelar):" "To go on, type $w (or just Enter to cancel):")"
    read -r a || return 1
    [ "$a" = "$w" ]
}

# ---------- mudancas / changes ----------
run() { if [ $DRY = 1 ]; then echo "  (dry-run) $*"; else "$@"; fi; }
note() { # item|type|value
    [ $DRY = 1 ] && return 0
    mkdir -p "$STATE_DIR" && touch "$STATE" || return 1
    grep -qxF -- "$1" "$STATE" || printf '%s\n' "$1" >>"$STATE"
}
forget() { [ -f "$STATE" ] && [ $DRY = 0 ] || return 0; grep -vxF -- "$1" "$STATE" >"$STATE.new"; mv "$STATE.new" "$STATE"; }
known() { [ -f "$STATE" ] && grep -qxF -- "$1" "$STATE"; }
put_file() { # item mode path < content ; nunca sobrescreve arquivo alheio / never overwrites a file it did not create
    local item=$1 mode=$2 path=$3 body; body=$(cat; printf x); body=${body%x}
    if [ -e "$R$path" ] && ! known "$item|file|$path"; then
        err "$path já existe e não foi criado por este script. Não mexi nele." "$path already exists and was not created by this script. Left alone."
        return 1
    fi
    if [ $DRY = 1 ]; then echo "  (dry-run) $(t "criaria" "would create") $path"; return 0; fi
    note "$item|file|$path" && mkdir -p "$(dirname "$R$path")" && printf '%s' "$body" >"$R$path" && chmod "$mode" "$R$path"
}
enable_service() { # item name
    note "$1|service|$2"
    run ln -sfn "/etc/sv/$2" "$R/var/service/$2"
}

# ---------- GRUB ----------
grub_line() { sed -n 's/^GRUB_CMDLINE_LINUX_DEFAULT=//p' "$GRUB" 2>/dev/null; }
grub_params() { local v; v=$(grub_line); v=${v#[\"\']}; printf '%s' "${v%[\"\']}"; }
in_grub() { case " $(grub_params) " in *" $1 "*) return 0 ;; esac; return 1; }
in_boot() { case " $(cat "$R/proc/cmdline") " in *" $1 "*) return 0 ;; esac; return 1; }
grub_usable() {
    [ -f "$GRUB" ] && [ -f "$CFG" ] && command -v grub-mkconfig >/dev/null && command -v grub-script-check >/dev/null || {
        err "Este PC não usa o GRUB no formato padrão do Void. Esta etapa não pode ser feita aqui." "This PC does not use GRUB the way Void sets it up. This step can't be done here."; return 1; }
    local n; n=$(grep -c '^GRUB_CMDLINE_LINUX_DEFAULT=' "$GRUB")
    if [ "$n" -gt 1 ] || ! grub_line | grep -qE "^(\"[^\"\$\`\\\\]*\"|'[^']*'|[^\"' ]*)\$"; then
        err "O arquivo /etc/default/grub tem um formato que não reconheço. Preferi não mexer." "/etc/default/grub has a format I don't recognise. I'd rather not touch it."; return 1
    fi
}
write_params() { # reescreve so a linha de parametros / rewrites only the parameter line
    local new=$1 tmp; tmp=$(mktemp) || return 1
    P=$new awk '/^GRUB_CMDLINE_LINUX_DEFAULT=/{print "GRUB_CMDLINE_LINUX_DEFAULT=\"" ENVIRON["P"] "\""; f=1; next} {print}
        END{if(!f) print "GRUB_CMDLINE_LINUX_DEFAULT=\"" ENVIRON["P"] "\""}' "$GRUB" >"$tmp" && cat "$tmp" >"$GRUB"
    local r=$?; rm -f "$tmp"; return $r
}
regen_grub() { # so troca o grub.cfg se o novo for valido / only replaces grub.cfg when the new one is valid
    local new=$CFG.fx-new
    if grub-mkconfig -o "$new" >/dev/null 2>&1 && grub-script-check "$new" && grep -q '^menuentry ' "$new"; then
        cp -p "$CFG" "$CFG.fx-old" && mv "$new" "$CFG" && chmod 600 "$CFG"
    else rm -f "$new"; return 1; fi
}
grub_change() { # add|del item param
    local op=$1 item=$2 p=$3 cur new w save
    grub_usable || return 1
    cur=$(grub_params); new=
    for w in $cur; do [ "$w" = "$p" ] || new="$new $w"; done
    [ $op = add ] && new="$new $p"
    new=${new# }
    if [ $DRY = 1 ]; then echo "  (dry-run) GRUB: $new"; return 0; fi
    save=$(mktemp) && cp "$GRUB" "$save" || return 1
    if write_params "$new" && regen_grub; then
        rm -f "$save"
        if [ $op = add ]; then note "$item|param|$p"; else forget "$item|param|$p"; fi
        REBOOT=1
    else
        cat "$save" >"$GRUB"; rm -f "$save"
        err "O GRUB recusou a mudança. Voltei ao que era; seu boot continua igual." "GRUB rejected the change. I put it back; your boot is unchanged."; return 1
    fi
}

# ---------- hardware ----------
rd() { cat "$R$1" 2>/dev/null; }
detect() {
    local d
    OS=$(sed -n 's/^ID=//p' "$R/etc/os-release" 2>/dev/null | tr -d '"')
    CPU=$(sed -n 's/^model name[^:]*: //p' "$R/proc/cpuinfo" | head -1)
    FAM=$(awk -F: '/^cpu family/{print $2+0; exit}' "$R/proc/cpuinfo")
    NCPU=$(grep -c '^processor' "$R/proc/cpuinfo")
    KIND=other
    if [ "$FAM" = 21 ]; then
        if grep -m1 '^flags' "$R/proc/cpuinfo" | grep -qw fma; then KIND=piledriver; else KIND=bulldozer; fi
    fi
    RAM_GB=$(awk '/^MemTotal/{print int($2/1048576+0.5)}' "$R/proc/meminfo")
    BOARD="$(rd /sys/class/dmi/id/board_vendor) $(rd /sys/class/dmi/id/board_name)"
    ARCH=$(xbps-uhelper arch 2>/dev/null)
    NB=0 HAS_AMD=0
    for d in "$R"/sys/bus/pci/devices/*; do
        case "$(cat "$d/vendor" 2>/dev/null):$(cat "$d/device" 2>/dev/null)" in
            0x1022:0x1401|0x1022:0x141b|0x1022:0x1571|0x1022:0x15b1|0x1022:0x1601) NB=1 ;;
        esac
        case "$(cat "$d/vendor" 2>/dev/null):$(cat "$d/class" 2>/dev/null)" in 0x1002:0x03*) HAS_AMD=1 ;; esac
    done
    # a placa AMD (amdgpu) com mais VRAM; ignora o video onboard / the amdgpu card with most VRAM
    GPU= GPU_ID= VRAM=0 VIS=0 CARD= BAR_MAX=0
    for d in "$R"/sys/class/drm/card[0-9]*; do
        [ -f "$d/device/mem_info_vram_total" ] || continue
        local v; v=$(cat "$d/device/mem_info_vram_total")
        [ "$v" -gt "$VRAM" ] || continue
        GPU=$d/device VRAM=$v CARD=${d##*/card} GPU_ID=$(cat "$d/device/device") VIS=$(cat "$d/device/mem_info_vis_vram_total")
    done
    if [ -n "$GPU" ] && [ -r "$GPU/resource0_resize" ]; then
        # bit n = 2^n MB
        local m=$((16#$(cat "$GPU/resource0_resize"))) n=0
        while [ $m -gt 1 ]; do m=$((m >> 1)); n=$((n + 1)); done
        BAR_MAX=$(((1 << n) * 1048576))
    fi
    LAST=$((NCPU - 2))-$((NCPU - 1))
}
mb() { echo $(($1 / 1048576)); }
rebar_state() { # active | testing | failed | pending | test-ready | available | unsupported
    if [ -z "$GPU" ] || [ $NB = 0 ] || [ "$FAM" != 21 ]; then echo unsupported
    elif [ $((VIS * 10)) -ge $((VRAM * 9)) ]; then
        if in_grub pci=big_root_window || ! in_boot pci=big_root_window; then echo active; else echo testing; fi
    elif in_boot pci=big_root_window; then echo failed
    elif in_grub pci=big_root_window; then echo pending
    elif [ "$BAR_MAX" -le "$VIS" ]; then echo unsupported
    elif [ -e "$TEST_ENTRY" ]; then echo test-ready
    else echo available; fi
}
polaris() { case "$GPU_ID" in 0x67[c-f]?|0x6fdf|0x69[89]?) return 0 ;; esac; return 1; }
sysval() { cat "$R/proc/sys/${1//.//}" 2>/dev/null; }
zram_on() { grep -q '^/dev/zram' "$R/proc/swaps"; }
mem_done()  { known "memory|done|1" || { zram_on && [ "$(sysval vm.swappiness)" -ge 100 ] && [ "$(sysval vm.dirty_bytes)" -gt 0 ]; } 2>/dev/null; }
irq_done()  { known "irq|service|fx-irq" || [ -e "$R/var/service/irq-affinity" ] || [ -L "$R/var/service/irq-affinity" ]; }
gm_done()   { known "gamemode|done|1" || { command -v gamemoderun >/dev/null && [ -f "$R$(user_home)/.config/gamemode.ini" ]; }; }
real_user() { local u=${SUDO_USER:-${DOAS_USER:-$(id -un)}}; [ "$u" = root ] && return 1; echo "$u"; }
user_home() { local u; u=$(real_user) || return 1; getent passwd "$u" | cut -d: -f6; }

show_check() {
    title "Seu computador" "Your computer"
    echo "  CPU:   $CPU ($NCPU)"
    echo "  $(t Placa Board): $BOARD"
    echo "  RAM:   $RAM_GB GB"
    if [ -n "$GPU" ]; then echo "  GPU:   AMD $GPU_ID, $(mb "$VRAM") MB"; else echo "  GPU:   $(t "nenhuma placa com driver amdgpu" "no card using the amdgpu driver")"; fi
    echo "  Kernel: $(uname -r)"
    echo
    case $KIND in
        piledriver) ok "Processador compatível (FX Piledriver, o mesmo tipo do FX-6300 e do FX-8350)." "Supported processor (Piledriver FX, same kind as the FX-6300 and FX-8350)." ;;
        bulldozer) warn "FX da primeira geração (Bulldozer). Estes ajustes servem, mas NÃO use o kernel nem o Mesa 'bdver2' do repositório." "First generation FX (Bulldozer). These tweaks are fine, but do NOT use the 'bdver2' kernel or Mesa from the repository." ;;
        *) err "Este processador não é um AMD FX. O script foi feito só para eles." "This processor is not an AMD FX. The script is only for those." ;;
    esac
    [ "$OS" = void ] || err "Este sistema não é o Void Linux." "This system is not Void Linux."
    [ "$OS" != void ] || if [ -z "$(base_missing)" ]; then ok "Void preparado: driver, Vulkan e Steam instalados." "Void prepared: driver, Vulkan and Steam installed."
        else warn "Void ainda não preparado para jogos (etapa 0)." "Void not prepared for gaming yet (step 0)."; fi
    case $(rebar_state) in
        active) ok "Resizable BAR: ligado. O processador enxerga $(mb "$VIS") MB da placa de vídeo." "Resizable BAR: on. The CPU sees $(mb "$VIS") MB of the graphics card." ;;
        testing) ok "Resizable BAR: funcionou neste teste, mas ainda não é permanente." "Resizable BAR: worked in this test, but it isn't permanent yet." ;;
        failed) err "Resizable BAR: o teste iniciou, mas a placa continua com $(mb "$VIS") MB." "Resizable BAR: the test booted, but the card still shows $(mb "$VIS") MB." ;;
        pending) warn "Resizable BAR: configurado, falta reiniciar." "Resizable BAR: configured, needs a reboot." ;;
        test-ready) warn "Resizable BAR: teste preparado. Reinicie e escolha 'FX Tune' no menu." "Resizable BAR: test ready. Reboot and pick 'FX Tune' in the menu." ;;
        available) warn "Resizable BAR: desligado ($(mb "$VIS") MB). Sua placa aceita até $(mb "$BAR_MAX") MB." "Resizable BAR: off ($(mb "$VIS") MB). Your card accepts up to $(mb "$BAR_MAX") MB." ;;
        *) warn "Resizable BAR: não disponível com esta placa de vídeo e este processador." "Resizable BAR: not available with this graphics card and processor." ;;
    esac
    if mem_done; then ok "Memória e disco: ajustados." "Memory and disk: tuned."; else warn "Memória e disco: sem ajustes." "Memory and disk: not tuned."; fi
    if gm_done; then ok "GameMode: instalado." "GameMode: installed."; else warn "GameMode: não configurado." "GameMode: not set up."; fi
    if irq_done; then ok "Interrupções: longe do jogo." "Interrupts: away from the game."; else warn "Interrupções: padrão do sistema." "Interrupts: system default."; fi
}

# ---------- 0. Preparar o Void / prepare Void ----------
base_missing() { # pacotes essenciais que faltam / essential packages not installed yet
    local p l="dbus"
    [ $HAS_AMD = 0 ] || l="$l linux-firmware-amd mesa-dri vulkan-loader mesa-vulkan-radeon mesa-vaapi Vulkan-Tools"
    if [ "$ARCH" = x86_64 ]; then
        l="$l void-repo-nonfree void-repo-multilib void-repo-multilib-nonfree"
        l="$l libgcc-32bit libstdc++-32bit libdrm-32bit libglvnd-32bit libva-32bit steam"
        [ $HAS_AMD = 0 ] || l="$l mesa-dri-32bit vulkan-loader-32bit mesa-vulkan-radeon-32bit"
    fi
    for p in $l; do xbps-query "$p" >/dev/null 2>&1 || printf '%s ' "$p"; done
}
in_video() { local u; u=$(real_user) || return 0; case " $(id -nG "$u") " in *" video "*) return 0 ;; esac; return 1; }
step_base() { # 0 = pode seguir / go on; 1 = parar aqui / stop here
    title "0. Preparar o Void para jogos" "0. Prepare Void for gaming"
    local miss repos= rest= p ups u
    failed() { err "A instalação falhou. Confira a internet e tente de novo; o que já foi instalado não se perde." "Installation failed. Check your internet and try again; what was already installed is kept."; }
    if ! ls "$R"/usr/share/xsessions/*.desktop "$R"/usr/share/wayland-sessions/*.desktop >/dev/null 2>&1; then
        warn "Este Void não tem área de trabalho (só a tela preta). O mais fácil é instalar pela imagem 'xfce' do site voidlinux.org." \
             "This Void has no desktop (just the black screen). The easiest way is to install from the 'xfce' image at voidlinux.org."
    fi
    [ "$ARCH" = x86_64 ] || warn "Seu Void é do tipo musl, que não tem Steam nem programas de 32 bits. Para jogos, use a imagem glibc." "Your Void is the musl kind, which has no Steam or 32-bit programs. For gaming, use the glibc image."
    [ $HAS_AMD = 1 ] || warn "Não achei placa de vídeo AMD. O driver da sua placa precisa ser instalado por você." "No AMD graphics card found. You need to install your card's driver yourself."
    miss=$(base_missing)
    ups=$(xbps-install -nuM 2>/dev/null | grep -c .)
    if [ -z "$miss" ] && [ "$ups" = 0 ] && in_video; then ok "Já está pronto. Nada a fazer." "Already prepared. Nothing to do."; return 0; fi
    t "- Atualiza o sistema ($ups pacotes pendentes)." "- Updates the system ($ups packages pending)."
    [ -z "$miss" ] || t "- Libera os repositórios de programas proprietários e de 32 bits, e instala driver de vídeo, Vulkan e Steam." "- Enables the proprietary and 32-bit repositories, and installs the graphics driver, Vulkan and Steam."
    [ -z "$miss" ] || echo "    $(t "Falta:" "Missing:") $miss"
    t "Pode baixar mais de 1 GB e demorar, conforme a internet. O 'Desfazer' não remove estes programas." "It may download over 1 GB and take a while, depending on your internet. 'Undo' does not remove these programs."
    if ! ask "Preparar agora?" "Prepare now?"; then
        [ -z "$miss" ] || warn "Sem isto, os jogos podem não abrir." "Without this, games may not start."
        return 0
    fi
    if [ "$(df -Pk "$R/" | awk 'NR==2{print int($4/1048576)}')" -lt 5 ]; then
        err "Há menos de 5 GB livres no disco. Libere espaço e tente de novo." "There is less than 5 GB free on the disk. Free some space and try again."; return 1
    fi
    # primeiro o proprio xbps, depois o sistema, depois os repositorios / xbps itself, then the system, then the repositories
    run xbps-install -Syu xbps || { failed; return 1; }
    run xbps-install -Syu || { failed; return 1; }
    for p in $miss; do case $p in void-repo-*) repos="$repos $p" ;; *) rest="$rest $p" ;; esac; done
    # shellcheck disable=SC2086
    { [ -z "$repos" ] || run xbps-install -Sy $repos; } && { [ -z "$rest" ] || run xbps-install -Sy $rest; } || { failed; return 1; }
    [ $DRY = 1 ] || [ -z "$(base_missing)" ] || { failed; return 1; }
    in_video || { u=$(real_user) && run usermod -aG video "$u"; }
    [ ! -d "$R/etc/sv/dbus" ] || [ -L "$R/var/service/dbus" ] || run ln -s /etc/sv/dbus "$R/var/service/dbus"
    ok "Void preparado." "Void is ready."
    [ "$ARCH" != x86_64 ] || t "Na Steam, ative: Configurações > Compatibilidade > Steam Play para todos os títulos. É o que faz os jogos de Windows rodarem." \
        "In Steam, turn on: Settings > Compatibility > Steam Play for all titles. That's what makes Windows games run."
    [ $DRY = 1 ] && return 0
    REBOOT=1
    warn "Reinicie o PC agora e abra este script de novo para continuar." "Reboot the PC now and open this script again to continue."
    return 1
}

# ---------- 1. Resizable BAR ----------
drop_test_entry() {
    [ -e "$TEST_ENTRY" ] || return 0
    run rm -f "$TEST_ENTRY"; forget "rebar|file|/etc/grub.d/42_fx_tune_test"
}
make_test_entry() {
    local block
    # copia a primeira entrada do menu e acrescenta o parametro / copies the first menu entry plus the parameter
    block=$(awk '/^menuentry /{f=1; sub(/^menuentry .*\{[ \t]*$/, "menuentry '"'FX Tune: $(t "teste do Resizable BAR" "Resizable BAR test")'"' --class void --class gnu-linux --class os {")}
        f&&/^[ \t]*savedefault/{next}
        f&&/^[ \t]*linux(16|efi)?[ \t]/{$0=$0 " pci=big_root_window"; k=1}
        f{print} f&&/^}/{exit} END{if(!k) exit 1}' "$CFG") || {
        err "Não consegui ler o menu do GRUB. Nada foi alterado." "Couldn't read the GRUB menu. Nothing was changed."; return 1; }
    printf '#!/bin/sh\nexec tail -n +3 "$0"\n%s\n' "$block" | put_file rebar 755 /etc/grub.d/42_fx_tune_test || return 1
    [ $DRY = 1 ] && return 0
    # o menu precisa aparecer para a pessoa escolher o teste / the menu must show up
    if grep -qE '^GRUB_TIMEOUT=["'"'"']?[0-2]["'"'"']?$|^GRUB_TIMEOUT_STYLE=' "$GRUB"; then
        cp "$GRUB" "$STATE_DIR/grub.timeout"
        sed -i -E 's/^GRUB_TIMEOUT=["'"'"']?[0-2]["'"'"']?$/GRUB_TIMEOUT=5/; s/^GRUB_TIMEOUT_STYLE=.*/GRUB_TIMEOUT_STYLE=menu/' "$GRUB"
        note "rebar|timeout|1"
    fi
    regen_grub || { restore_timeout; rm -f "$TEST_ENTRY"; forget "rebar|file|/etc/grub.d/42_fx_tune_test"
        err "O GRUB recusou a mudança. Voltei ao que era; seu boot continua igual." "GRUB rejected the change. I put it back; your boot is unchanged."; return 1; }
}
restore_timeout() {
    known "rebar|timeout|1" || return 0
    local k v
    for k in GRUB_TIMEOUT GRUB_TIMEOUT_STYLE; do
        v=$(grep -m1 "^$k=" "$STATE_DIR/grub.timeout") && sed -i "s|^$k=.*|$v|" "$GRUB"
    done
    forget "rebar|timeout|1"
}
step_rebar() {
    title "1. Resizable BAR (o maior ganho)" "1. Resizable BAR (the biggest win)"
    case $(rebar_state) in
        active) ok "Já está ligado. Nada a fazer." "Already on. Nothing to do."
            in_boot pci=big_root_window && [ -e "$TEST_ENTRY" ] && { drop_test_entry; [ $DRY = 1 ] || regen_grub; }; return 0 ;;
        pending) warn "Já está configurado. Reinicie o PC." "Already configured. Reboot the PC."; return 0 ;;
        unsupported) warn "Não disponível nesta máquina: precisa de um AMD FX e de uma placa AMD que aceite BAR maior." "Not available on this machine: it needs an AMD FX and an AMD card that accepts a larger BAR."; return 0 ;;
        test-ready) warn "O teste já está pronto. Reinicie e escolha 'FX Tune' no menu preto que aparece antes do Void." "The test is ready. Reboot and pick 'FX Tune' in the black menu that shows up before Void."; return 0 ;;
        failed) err "O PC iniciou com o ajuste, mas a placa de vídeo não aumentou a janela. Não vale a pena manter." "The PC booted with the tweak, but the graphics card didn't enlarge its window. Not worth keeping."
            if in_grub pci=big_root_window; then
                known "rebar|param|pci=big_root_window" && ask "Remover o ajuste?" "Remove the tweak?" && grub_change del rebar pci=big_root_window
            elif [ -e "$TEST_ENTRY" ]; then drop_test_entry; [ $DRY = 1 ] || regen_grub; fi
            return 0 ;;
        testing)
            ok "Funcionou! O processador agora enxerga $(mb "$VIS") MB da placa de vídeo." "It worked! The CPU now sees $(mb "$VIS") MB of the graphics card."
            t "Antes de deixar permanente, jogue um pouco e veja se está tudo estável." "Before making it permanent, play for a while and see if everything is stable."
            ask "Já testou e quer deixar permanente?" "Have you tested it and want to make it permanent?" || return 0
            drop_test_entry
            grub_change add rebar pci=big_root_window && ok "Pronto, agora é permanente." "Done, it's permanent now."
            return 0 ;;
    esac
    t "Hoje o processador só enxerga $(mb "$VIS") MB dos $(mb "$VRAM") MB da placa de vídeo. Este ajuste libera o resto." \
      "Right now the CPU only sees $(mb "$VIS") MB of the card's $(mb "$VRAM") MB. This tweak opens up the rest."
    t "No PC de referência, Red Dead Redemption 2 foi de 27-32 para cerca de 58 FPS. Outros jogos podem não ganhar nada." \
      "On the reference PC, Red Dead Redemption 2 went from 27-32 to about 58 FPS. Other games may gain nothing."
    t "Risco: em algumas placas-mãe o PC pode travar ao iniciar. Por isso vamos TESTAR antes: seu boot normal não muda." \
      "Risk: on some motherboards the PC may hang while booting. So we TEST first: your normal boot stays the same."
    ask "Preparar o teste?" "Prepare the test?" || return 0
    grub_usable && make_test_entry || return 1
    REBOOT=1
    ok "Teste preparado. Agora:" "Test ready. Now:"
    t "  1. Reinicie o PC." "  1. Reboot the PC."
    t "  2. No menu preto que aparece antes do Void, desça com as setas até 'FX Tune' e aperte Enter." "  2. In the black menu shown before Void, use the arrows to go to 'FX Tune' and press Enter."
    t "  3. Se iniciar bem, abra este script de novo para deixar permanente." "  3. If it boots fine, open this script again to make it permanent."
    t "  Se travar, segure o botão de ligar para desligar e inicie normalmente. Nada terá mudado." "  If it hangs, hold the power button to turn it off and boot normally. Nothing will have changed."
}

# ---------- 2. Memoria, disco e rede / memory, disk, network ----------
step_memory() {
    title "2. Memória, disco e rede" "2. Memory, disk and network"
    mem_done && { ok "Já está ajustado. Nada a fazer." "Already tuned. Nothing to do."; return 0; }
    local z=$((RAM_GB / 2)) db=1073741824 bg=268435456 body=
    [ $z -gt 12 ] && z=12; [ $z -lt 1 ] && z=1
    [ "$RAM_GB" -lt 12 ] && db=536870912 bg=134217728
    t "- Cria uma área de memória comprimida (zram) de até $z GB, para o PC não engasgar quando a RAM enche." "- Creates up to $z GB of compressed memory (zram), so the PC doesn't choke when RAM fills up."
    t "- Grava no disco em porções menores, para evitar travadinhas." "- Writes to disk in smaller chunks, to avoid stutter."
    t "- Aumenta um limite que alguns jogos de Windows exigem." "- Raises a limit some Windows games need."
    t "- Usa um controle de rede mais moderno (BBR)." "- Uses a more modern network control (BBR)."
    t "Risco: baixo. Dá para desfazer pelo menu." "Risk: low. You can undo it from the menu."
    ask "Aplicar?" "Apply?" || return 0
    add() { [ -e "$R/proc/sys/${1//.//}" ] && body="$body$1 = $2"$'\n'; }
    if zram_on; then
        warn "Você já tem zram; mantive o seu." "You already have zram; I kept yours."
    else
        put_file memory 755 /etc/sv/fx-zram/run <<EOS || return 1
#!/bin/sh
# fx-tune: swap comprimido em RAM / compressed swap in RAM
exec 2>&1
if ! grep -q '^/dev/zram' /proc/swaps; then
    modprobe zram
    dev=\$(zramctl --find --size ${z}G --algorithm lz4) || dev=\$(zramctl --find --size ${z}G) || exec pause
    mkswap "\$dev" >/dev/null && swapon -p 100 "\$dev"
fi
exec pause
EOS
        enable_service memory fx-zram
    fi
    add vm.swappiness 150; add vm.page-cluster 0
    add vm.dirty_bytes $db; add vm.dirty_background_bytes $bg
    add vm.vfs_cache_pressure 50
    [ "$(sysval vm.max_map_count)" -lt 1048576 ] 2>/dev/null && add vm.max_map_count 1048576
    add kernel.sched_autogroup_enabled 0
    [ $DRY = 1 ] || { modprobe tcp_bbr; modprobe sch_fq_codel; } 2>/dev/null
    if grep -qw bbr "$R/proc/sys/net/ipv4/tcp_available_congestion_control" 2>/dev/null; then
        add net.ipv4.tcp_congestion_control bbr; add net.core.default_qdisc fq_codel
    fi
    { echo "# fx-tune"; printf '%s' "$body"; } | put_file memory 644 /etc/sysctl.d/95-fx-tune.conf || return 1
    put_file memory 644 /etc/udev/rules.d/60-fx-tune-disk.rules <<'EOS' || return 1
# fx-tune: SSD SATA com mq-deadline / SATA SSDs on mq-deadline
ACTION=="add|change", KERNEL=="sd[a-z]", ATTR{queue/rotational}=="0", ATTR{queue/scheduler}="mq-deadline"
EOS
    run sysctl -q -p "$R/etc/sysctl.d/95-fx-tune.conf" || warn "Algum ajuste só vai valer depois de reiniciar." "Some settings will only apply after a reboot."
    run udevadm control --reload; run udevadm trigger --subsystem-match=block --action=change
    note "memory|done|1"
    ok "Memória, disco e rede ajustados." "Memory, disk and network tuned."
}

# ---------- 3. GameMode ----------
step_gamemode() {
    title "3. GameMode" "3. GameMode"
    gm_done && { ok "Já está instalado. Nada a fazer." "Already installed. Nothing to do."; how_gamemode; return 0; }
    t "Deixa o processador e a placa de vídeo no máximo só enquanto o jogo está aberto, e volta ao normal depois." "Runs the CPU and graphics card at full speed only while a game is open, then goes back to normal."
    t "Risco: baixo. O PC esquenta um pouco mais durante o jogo." "Risk: low. The PC runs a bit warmer while playing."
    ask "Instalar?" "Install?" || return 0
    local u h pk=gamemode
    u=$(real_user) && h=$(user_home) || { err "Rode o script com seu usuário normal, não como root." "Run the script as your normal user, not as root."; return 1; }
    xbps-query -R -p pkgver libgamemode-32bit >/dev/null 2>&1 && pk="$pk libgamemode-32bit"
    # shellcheck disable=SC2086
    run xbps-install -Sy $pk || { err "A instalação falhou. Atualize o Void (sudo xbps-install -Su), reinicie e tente de novo." "Installation failed. Update Void (sudo xbps-install -Su), reboot and try again."; return 1; }
    if ! id -nG "$u" | grep -qw gamemode; then
        getent group gamemode >/dev/null || run groupadd -r gamemode
        run usermod -aG gamemode "$u" && note "gamemode|group|$u"
    fi
    if [ -e "$R$h/.config/gamemode.ini" ]; then warn "Mantive o seu gamemode.ini." "Kept your gamemode.ini."
    else
        { printf '; fx-tune\n[general]\ndesiredgov=performance\nrenice=0\nsoftrealtime=off\ninhibit_screensaver=1\n\n[cpu]\npark_cores=no\npin_cores=no\n'
          [ -z "$GPU" ] || printf '\n[gpu]\napply_gpu_optimisations=accept-responsibility\ngpu_device=%s\namd_performance_level=high\n' "$CARD"
        } | put_file gamemode 644 "$h/.config/gamemode.ini" && run chown "$u:" "$R$h/.config" "$R$h/.config/gamemode.ini"
    fi
    note "gamemode|done|1"; REBOOT=1
    ok "GameMode instalado. Vale depois de reiniciar." "GameMode installed. Takes effect after a reboot."; how_gamemode
}
how_gamemode() {
    t "Para usar na Steam: Propriedades do jogo > Opções de inicialização:" "To use it on Steam: game Properties > Launch options:"
    if [ -z "$(not_installed MangoHud)" ]; then echo "    mangohud gamemoderun %command%"; else echo "    gamemoderun %command%"; fi
}

# ---------- 3b. Programas extras / extra programs ----------
not_installed() { local p; for p; do xbps-query "$p" >/dev/null 2>&1 || printf '%s ' "$p"; done; }
step_extras() {
    title "Programas extras (opcional)" "Extra programs (optional)"
    local want= m32= list="" row pk pt en
    if [ "$ARCH" = x86_64 ] && [ -z "$(not_installed void-repo-multilib)" ]; then m32=" MangoHud-32bit"; fi
    list="lutris wine wine-mono wine-gecko winetricks|Lutris + Wine: jogos de fora da Steam (Epic, GOG, instaladores .exe)|Lutris + Wine: games from outside Steam (Epic, GOG, .exe installers)
MangoHud$m32|MangoHud: mostra FPS, temperatura e uso da placa durante o jogo|MangoHud: shows FPS, temperature and GPU usage while you play
protontricks|Protontricks: conserta jogos da Steam que pedem componentes do Windows|Protontricks: fixes Steam games that need Windows components
gamescope|Gamescope: muda a resolução e limita o FPS por jogo|Gamescope: sets resolution and FPS limit per game
obs|OBS Studio: grava e transmite a tela|OBS Studio: records and streams your screen"
    while IFS='|' read -r pk pt en <&3; do
        # shellcheck disable=SC2086
        row=$(not_installed $pk)
        [ -n "$row" ] || continue
        ask "- $pt. Instalar?" "- $en. Install?" && want="$want $row"
    done 3<<<"$list"
    if [ -z "$want" ]; then ok "Nada para instalar." "Nothing to install."; return 0; fi
    # shellcheck disable=SC2086
    run xbps-install -Sy $want || { err "A instalação falhou. Atualize o Void (sudo xbps-install -Su), reinicie e tente de novo." "Installation failed. Update Void (sudo xbps-install -Su), reboot and try again."; return 1; }
    ok "Programas instalados. Eles aparecem no menu do sistema." "Programs installed. You'll find them in the system menu."
    case "$want" in *MangoHud*) how_gamemode ;; esac
}

# ---------- 4. Interrupcoes / interrupts ----------
step_irq() {
    title "4. Interrupções longe do jogo" "4. Interrupts away from the game"
    irq_done && { ok "Já está ajustado. Nada a fazer." "Already set. Nothing to do."; return 0; }
    if [ "$NCPU" -lt 6 ]; then warn "Só vale a pena com 6 núcleos ou mais." "Only worth it with 6 cores or more."; return 0; fi
    if [ -L "$R/var/service/irqbalance" ]; then warn "Você usa o irqbalance, que faz o contrário disto. Pulei." "You use irqbalance, which does the opposite. Skipped."; return 0; fi
    t "Placa de vídeo, rede, disco, som e USB passam a ser atendidos pelos núcleos $LAST. Os outros $((NCPU - 2)) ficam livres para o jogo." \
      "Graphics, network, disk, sound and USB get handled by cores $LAST. The other $((NCPU - 2)) stay free for the game."
    t "Risco: baixo. O ganho varia; a ideia é ter menos travadinhas." "Risk: low. The gain varies; the idea is less stutter."
    ask "Aplicar?" "Apply?" || return 0
    put_file irq 755 /etc/sv/fx-irq/run <<'EOS' || return 1
#!/bin/sh
# fx-tune: interrupcoes no ultimo modulo do FX / interrupts on the last FX module
exec 2>&1
n=$(getconf _NPROCESSORS_ONLN)
[ "$n" -ge 6 ] || exec pause
cpus=$((n - 2))-$((n - 1))
nets=$(for d in /sys/class/net/*/device; do [ -e "$d" ] && basename "${d%/device}"; done | paste -sd'|')
pat="amdgpu|ahci|snd_hda_intel|xhci_hcd|ehci_hcd|ohci_hcd${nets:+|$nets}"
apply() {
    grep -E "$pat" /proc/interrupts | cut -d: -f1 | tr -d ' ' | while read -r irq; do
        echo "$cpus" >"/proc/irq/$irq/smp_affinity_list" 2>/dev/null || :
    done
}
apply; sleep 20; apply    # de novo, para drivers que carregam tarde / again, for late drivers
exec pause
EOS
    enable_service irq fx-irq
    ok "Interrupções ajustadas." "Interrupts set."
}

# ---------- 5. vm_size ----------
step_vmsize() {
    title "5. Correção para alguns jogos DirectX 12" "5. Fix for some DirectX 12 games"
    # em GPUs mais novas o padrao ja e muito maior; 512 pioraria / newer GPUs already default to far more
    if ! polaris; then warn "Só serve para placas Polaris (RX 460 a RX 590). Pulei." "Only for Polaris cards (RX 460 to RX 590). Skipped."; return 0; fi
    if in_grub amdgpu.vm_size=512; then ok "Já está configurado." "Already configured."; return 0; fi
    t "Alguns jogos, como Attack on Titan 3, fecham ao carregar por falta de espaço de endereços na placa. Isto aumenta o espaço." \
      "Some games, such as Attack on Titan 3, crash while loading because the card runs out of address space. This raises it."
    t "Não aumenta FPS. Risco: baixo." "It doesn't raise FPS. Risk: low."
    ask "Aplicar?" "Apply?" || return 0
    grub_change add vmsize amdgpu.vm_size=512 && ok "Pronto. Vale depois de reiniciar." "Done. Takes effect after a reboot."
}

# ---------- 6. RX 580 2048SP ----------
step_gpu() {
    title "6. Overclock da memória da RX 580 2048SP (avançado)" "6. RX 580 2048SP memory overclock (advanced)"
    if [ "$GPU_ID" != 0x6fdf ]; then warn "Os valores foram testados só na RX 580 2048SP. Sua placa é outra: pulei." "The values were only tested on the RX 580 2048SP. Yours is a different card: skipped."; return 0; fi
    if [ -L "$R/var/service/rx580-oc" ]; then ok "Já está permanente." "Already permanent."; return 0; fi
    warn "Cada placa é diferente. O que funcionou no PC de referência (memória a 2000 MHz, limite de 140 W) pode travar ou mostrar defeitos na imagem no seu." \
         "Every card is different. What worked on the reference PC (memory at 2000 MHz, 140 W limit) may hang or show glitches on yours."
    if ! grep -q '^OD_MCLK' "$GPU/pp_od_clk_voltage" 2>/dev/null; then
        if in_grub amdgpu.ppfeaturemask=0xffffffff; then warn "Falta reiniciar para liberar o ajuste." "Reboot first to unlock this."; return 0; fi
        t "Primeiro é preciso liberar o controle da placa e reiniciar. Isto ainda não muda a velocidade." "First the card's controls must be unlocked, then a reboot. This doesn't change any speed yet."
        ask_word || return 0
        grub_change add gpu amdgpu.ppfeaturemask=0xffffffff && ok "Reinicie e volte a esta opção." "Reboot and come back to this option."
        return 0
    fi
    [ -f "$HERE/gpu/rx580-oc" ] || { err "Falta o arquivo gpu/rx580-oc. Baixe o repositório inteiro." "gpu/rx580-oc is missing. Download the whole repository."; return 1; }
    local lvl mclk watts
    lvl=$(sed -n 's/^gpu|tested|//p' "$STATE" 2>/dev/null | tail -1)
    if [ -z "$lvl" ]; then
        t "Escolha o nível. Comece pelo 1 e só suba se ficar estável:" "Pick a level. Start with 1 and only go up if it stays stable:"
        t "  1) Só o limite de energia: 140 W" "  1) Power limit only: 140 W"
        t "  2) Leve: memória a 1875 MHz, 140 W" "  2) Light: memory at 1875 MHz, 140 W"
        t "  3) Igual ao PC de referência: memória a 2000 MHz, 140 W" "  3) Same as the reference PC: memory at 2000 MHz, 140 W"
        printf '> '; read -r lvl || return 0
        case "$lvl" in 1) mclk=1750 ;; 2) mclk=1875 ;; 3) mclk=2000 ;; *) return 0 ;; esac
        watts=140
        t "Vou aplicar só até você desligar o PC. Se travar, é só reiniciar: volta ao normal." "I'll apply it only until you turn the PC off. If it hangs, just reboot: it goes back to normal."
        ask_word || return 0
        put_file gpu 755 /usr/local/sbin/rx580-oc <"$HERE/gpu/rx580-oc" || return 1
        run "$R/usr/local/sbin/rx580-oc" mclk $mclk && run "$R/usr/local/sbin/rx580-oc" power $watts || { err "A placa recusou o ajuste." "The card refused the setting."; return 1; }
        note "gpu|tested|$mclk"
        ok "Aplicado até desligar. Jogue pelo menos uma hora e volte aqui para deixar permanente." "Applied until power off. Play for at least an hour, then come back here to make it permanent."
        return 0
    fi
    ask "Jogou pelo menos uma hora sem travar e sem defeitos na imagem?" "Did you play for at least an hour with no hangs or glitches?" || { 
        if ask "Voltar ao padrão agora, para poder escolher um nível menor?" "Go back to stock now, so you can pick a lower level?"; then
            run "$R/usr/local/sbin/rx580-oc" reset; forget "gpu|tested|$lvl"; fi
        return 0; }
    sed "s/mclk 2000/mclk $lvl/" "$HERE/system/runit/rx580-oc/run" | put_file gpu 755 /etc/sv/rx580-oc/run || return 1
    enable_service gpu rx580-oc
    ok "Agora é aplicado toda vez que o PC liga." "It's now applied every time the PC starts."
}

# ---------- 7. mitigations ----------
step_mitigations() {
    title "7. Desligar proteções do processador (avançado)" "7. Turn off CPU protections (advanced)"
    if in_grub mitigations=off; then warn "Já estão desligadas." "Already off."; return 0; fi
    warn "Deixa o PC mais rápido em algumas tarefas, mas permite que um programa ou site malicioso tente ler senhas da memória." \
         "Makes the PC faster at some tasks, but lets a malicious program or website try to read passwords from memory."
    warn "NÃO faça isso se você usa este PC para banco, compras ou trabalho." "Do NOT do this if you use this PC for banking, shopping or work."
    ask_word || return 0
    grub_change add mitigations mitigations=off && ok "Pronto. Vale depois de reiniciar." "Done. Takes effect after a reboot."
}

# ---------- desfazer / undo ----------
undo_item() {
    local item=$1 kind val line regen=0 rc=0; local -a rows
    mapfile -t rows < <(grep "^$item|" "$STATE" 2>/dev/null)
    [ ${#rows[@]} -gt 0 ] || return 0
    for line in "${rows[@]}"; do
        IFS='|' read -r _ kind val <<<"$line"
        [ "$kind" = service ] || continue
        run rm -f "$R/var/service/$val"
        [ $DRY = 1 ] || [ -n "$R" ] || { sleep 1; sv force-stop "/etc/sv/$val" >/dev/null 2>&1; }
        [ "$val" != fx-zram ] || [ $DRY = 1 ] || [ -n "$R" ] || awk '/^\/dev\/zram/{print $1}' /proc/swaps | while read -r z; do swapoff "$z" && zramctl --reset "$z"; done
        [ "$val" != rx580-oc ] || run "$R/usr/local/sbin/rx580-oc" reset
        forget "$line"
    done
    for line in "${rows[@]}"; do
        IFS='|' read -r _ kind val <<<"$line"
        case $kind in
            param) grub_change del "$item" "$val" || rc=1 ;;
            timeout) [ $DRY = 1 ] || restore_timeout; regen=1 ;;
            file)
                if [ $DRY = 1 ]; then echo "  (dry-run) $(t "removeria" "would remove") $val"; continue; fi
                case $val in /etc/grub.d/*) regen=1 ;; esac
                rm -f "$R$val"
                case $val in /etc/sv/*/run) rm -rf "$R${val%/run}/supervise"; rmdir "$R${val%/run}" 2>/dev/null ;; esac
                forget "$line" ;;
            group) run gpasswd -d "$val" gamemode >/dev/null; forget "$line" ;;
            done|tested) forget "$line" ;;
        esac
    done
    [ $regen = 0 ] || [ $DRY = 1 ] || regen_grub || rc=1
    REBOOT=1; return $rc
}
step_undo() {
    title "Desfazer" "Undo"
    if [ ! -s "$STATE" ]; then ok "Este script ainda não alterou nada." "This script hasn't changed anything yet."; return 0; fi
    t "Isto remove tudo o que este script configurou:" "This removes everything this script set up:"
    cut -d'|' -f1 "$STATE" | sort -u | sed 's/^/  - /'
    t "Programas instalados (GameMode) continuam no PC. O que você já tinha antes não é tocado." "Installed programs (GameMode) stay. What you already had isn't touched."
    ask "Desfazer tudo?" "Undo everything?" || return 0
    local i bad=0
    for i in $(cut -d'|' -f1 "$STATE" | sort -u); do undo_item "$i" || bad=1; done
    if [ $bad = 0 ]; then ok "Desfeito. Reinicie o PC para voltar totalmente ao normal." "Undone. Reboot the PC to be fully back to normal."
    else err "Alguma parte não pôde ser desfeita. Rode de novo." "Something couldn't be undone. Run it again."; fi
}

# ---------- inicio / start ----------
become_root() {
    [ $DRY = 1 ] || [ -n "$R" ] || [ "$(id -u)" = 0 ] && return 0
    t "Para alterar o sistema, preciso da sua senha. Ela não aparece enquanto você digita." "To change the system I need your password. It won't show while you type."
    if command -v sudo >/dev/null; then exec sudo bash "$HERE/$(basename "$0")" --lang $L "${ARGS[@]}"
    elif command -v doas >/dev/null; then exec doas bash "$HERE/$(basename "$0")" --lang $L "${ARGS[@]}"
    else err "Não encontrei sudo nem doas." "Neither sudo nor doas was found."; exit 1; fi
}
detect
if [ $MODE = check ]; then show_check; exit 0; fi
if [ $MODE = menu ]; then
    if [ "$OS" != void ] || [ $KIND = other ]; then show_check; exit 1; fi
fi
if [ $MODE = menu ]; then
    warn "BETA: este script ainda não foi testado em uma instalação real. Tenha um backup dos seus arquivos." "BETA: this script has not been tested on a real installation yet. Keep a backup of your files."
    [ $DRY = 1 ] || t "    Para só ver o que ele faria, sem mudar nada: bash fx-tune.sh --dry-run" "    To only see what it would do, changing nothing: bash fx-tune.sh --dry-run"
fi
become_root
if [ $MODE = undo ]; then step_undo; exit; fi

show_check
while :; do
    echo
    t "O que você quer fazer?" "What do you want to do?"
    t "  1) Configuração recomendada (pergunta antes de cada etapa)" "  1) Recommended setup (asks before each step)"
    t "  2) Escolher uma etapa" "  2) Pick a single step"
    t "  3) Opções avançadas (mais risco)" "  3) Advanced options (more risk)"
    t "  4) Ver o diagnóstico de novo" "  4) Show the diagnosis again"
    t "  5) Desfazer tudo" "  5) Undo everything"
    t "  0) Sair" "  0) Quit"
    printf '> '; read -r c || c=0
    case "$c" in
        1) if step_base; then step_memory; step_gamemode; step_extras; step_irq; step_vmsize; step_rebar; fi ;;
        2) t "0) Preparar o Void  1) Resizable BAR  2) Memória e disco  3) GameMode  4) Interrupções  5) Jogos DirectX 12  6) Programas extras" "0) Prepare Void  1) Resizable BAR  2) Memory and disk  3) GameMode  4) Interrupts  5) DirectX 12 games  6) Extra programs"
           printf '> '; read -r c || c=
           case "$c" in 0) step_base ;; 1) step_rebar ;; 2) step_memory ;; 3) step_gamemode ;; 4) step_irq ;; 5) step_vmsize ;; 6) step_extras ;; esac ;;
        3) t "1) Overclock da RX 580 2048SP  2) Desligar proteções do processador" "1) RX 580 2048SP overclock  2) Turn off CPU protections"
           printf '> '; read -r c || c=
           case "$c" in 1) step_gpu ;; 2) step_mitigations ;; esac ;;
        4) detect; show_check ;;
        5) step_undo ;;
        0) [ $REBOOT = 0 ] || [ $DRY = 1 ] || warn "Reinicie o PC para tudo valer." "Reboot the PC for everything to take effect."; exit 0 ;;
    esac
done
