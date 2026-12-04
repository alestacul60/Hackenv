#!/usr/bin/env bash
# extras — Oh My Tmux + Neovim con NvChad, aparte de hackenv.
#
#   ./extras.sh               instala los dos
#   ./extras.sh --solo-tmux   solo Oh My Tmux
#   ./extras.sh --solo-nvim   solo Neovim + NvChad
#   ./extras.sh --sin-node    no instalar nodejs/npm (algunos servidores de lenguaje no andarán)
#   ./extras.sh --force       reinstalar aunque ya esté
#
# No borra nada tuyo: la configuración anterior se mueve a ~/.cache/hackenv/backup-*.
# Se puede volver a ejecutar sin problema.
set -Eeuo pipefail

readonly SHARE="/usr/local/share/hackenv"

# Versiones fijadas (commits verificados el 2026-12-04)
readonly OMT_REPO="https://github.com/gpakosz/.tmux.git"
readonly OMT_COMMIT="58a3dcc0d718ec0fa1c0d5a2fddd640a1ad7a5b7"
readonly NVCHAD_REPO="https://github.com/NvChad/starter.git"
readonly NVCHAD_COMMIT="e3572e1f5e1c297212c3deeb17b7863139ce663e"
readonly NVIM_MIN="0.11"

C_0=$'\e[0m'; C_B=$'\e[1m'; C_OK=$'\e[32m'; C_ERR=$'\e[31m'; C_WARN=$'\e[33m'; C_INF=$'\e[34m'
[[ -t 1 ]] || { C_0=; C_B=; C_OK=; C_ERR=; C_WARN=; C_INF=; }
title() { printf '\n%s━━ %s %s\n' "$C_B" "$1" "$C_0"; }
info()  { printf '%s[*]%s %s\n' "$C_INF" "$C_0" "$*"; }
okay()  { printf '%s[+]%s %s\n' "$C_OK" "$C_0" "$*"; }
warn()  { printf '%s[!]%s %s\n' "$C_WARN" "$C_0" "$*"; }
die()   { printf '%s[-]%s %s\n' "$C_ERR" "$C_0" "$*" >&2; exit 1; }
retry() { local n=$1 i; shift; for ((i = 1; i <= n; i++)); do "$@" && return 0; (( i < n )) && sleep $((i * 3)); done; return 1; }

DO_TMUX=1; DO_NVIM=1; NODE=1; FORCE=0
usage() { sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'; }
while (( $# )); do
  case $1 in
    --solo-tmux) DO_NVIM=0; shift ;;
    --solo-nvim) DO_TMUX=0; shift ;;
    --sin-node)  NODE=0; shift ;;
    --force)     FORCE=1; shift ;;
    -h|--help)   usage; exit 0 ;;
    *) usage; die "opción desconocida: $1" ;;
  esac
done

trap 'printf "%s[-]%s falló (línea %s): %s\n" "$C_ERR" "$C_0" "$LINENO" "$BASH_COMMAND" >&2' ERR

BACKUP="$HOME/.cache/hackenv/backup-$(date +%Y%m%d-%H%M%S)"
# Mueve lo que exista al respaldo (no borra nada).
backup() {
  local p
  for p in "$@"; do
    [[ -e $p || -L $p ]] || continue
    mkdir -p "$BACKUP"
    mv "$p" "$BACKUP/$(echo "${p#"$HOME"/}" | tr / _)"
    info "movido a respaldo: ${p/#$HOME/\~}"
  done
}

# Clona un repo en un commit exacto y verifica que HEAD sea ese commit.
# Uso: clone_pinned REPO COMMIT DESTINO [sudo]
clone_pinned() {
  local repo=$1 commit=$2 dest=$3 s=${4:-}
  $s rm -rf "$dest"
  $s mkdir -p "$dest"
  $s git -C "$dest" init -q
  $s git -C "$dest" remote add origin "$repo"
  # shellcheck disable=SC2086  # $s vacío tiene que desaparecer, no quedar como ""
  retry 3 $s git -C "$dest" fetch -q --depth 1 origin "$commit"
  $s git -C "$dest" -c advice.detachedHead=false checkout -q FETCH_HEAD
  [[ $($s git -C "$dest" rev-parse HEAD) == "$commit" ]] || die "$repo: el commit no coincide con el esperado."
}

apt_install() {
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -y "$@"
}

# ======================================================================
preflight() {
  title "Chequeos previos"
  [[ $EUID -ne 0 ]] || die "no lo ejecutes como root: usá tu usuario normal (se pide sudo cuando hace falta)."
  command -v apt-get >/dev/null || die "este script es para Kali / Debian (apt)."
  info "pidiendo permisos de sudo…"
  sudo -v || die "sudo es necesario."
  retry 3 curl -fsS --max-time 15 -o /dev/null https://github.com || die "no hay conexión a github.com."
  okay "conexión a internet"
  local pkgs=(git curl)
  (( DO_TMUX )) && pkgs+=(tmux)
  (( DO_NVIM )) && pkgs+=(neovim ripgrep gcc make unzip xclip)
  info "instalando: ${pkgs[*]}"
  apt_install "${pkgs[@]}"
  if (( DO_NVIM && NODE )); then
    apt_install nodejs npm || warn "no pude instalar nodejs/npm: algunos servidores de lenguaje no andarán."
  fi
  okay "paquetes listos"
}

# ======================================================================
install_tmux() {
  title "Oh My Tmux"
  local dir="$SHARE/oh-my-tmux" conf="$HOME/.config/tmux"

  if [[ -d $dir/.git ]] && [[ $(sudo git -C "$dir" rev-parse HEAD 2>/dev/null) == "$OMT_COMMIT" ]] && (( ! FORCE )); then
    info "Oh My Tmux ya está en el commit fijado"
  else
    sudo mkdir -p "$SHARE"
    clone_pinned "$OMT_REPO" "$OMT_COMMIT" "$dir" sudo
    sudo chmod -R go-w "$dir"
    okay "Oh My Tmux ${OMT_COMMIT:0:7} verificado (de root, en $dir)"
  fi

  # Si ya está enlazado a nuestro archivo, no hay nada que hacer.
  if [[ $(readlink "$conf/tmux.conf" 2>/dev/null) == "$dir/.tmux.conf" ]] && (( ! FORCE )); then
    info "tu tmux ya usa Oh My Tmux"
  else
    # tmux lee ~/.tmux.conf antes que ~/.config/tmux: si existe, taparía la configuración nueva.
    backup "$HOME/.tmux.conf" "$HOME/.tmux.conf.local" "$conf"
    mkdir -p "$conf"
    ln -s "$dir/.tmux.conf" "$conf/tmux.conf"
    cp "$dir/.tmux.conf.local" "$conf/tmux.conf.local"
    okay "configuración: ~/.config/tmux/tmux.conf.local (tus cambios van ahí)"
  fi

  if [[ -n ${TMUX:-} ]]; then
    tmux source-file "$conf/tmux.conf" 2>/dev/null && info "recargado en la sesión de tmux actual" || true
  fi
}

# ======================================================================
version_ge() { [[ $(printf '%s\n%s\n' "$2" "$1" | sort -V | head -n1) == "$2" ]]; }

install_nvim() {
  title "Neovim + NvChad"
  local cfg="$HOME/.config/nvim" marker="$HOME/.config/nvim/.hackenv-nvchad" ver
  ver=$(nvim --version | head -n1 | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -n1)
  version_ge "$ver" "$NVIM_MIN" || die "Neovim $ver es muy viejo: NvChad pide $NVIM_MIN o más. Actualizá el sistema (sudo apt full-upgrade) y volvé a probar."
  okay "Neovim $ver"

  if [[ $(cat "$marker" 2>/dev/null) == "$NVCHAD_COMMIT" ]] && (( ! FORCE )); then
    info "NvChad ya está instalado"
  else
    # Config y datos de otra configuración de nvim chocarían con NvChad: se respaldan los cuatro.
    backup "$cfg" "$HOME/.local/share/nvim" "$HOME/.local/state/nvim" "$HOME/.cache/nvim"
    clone_pinned "$NVCHAD_REPO" "$NVCHAD_COMMIT" "$cfg"
    rm -rf "$cfg/.git"          # el starter es una plantilla: la config pasa a ser tuya
    echo "$NVCHAD_COMMIT" > "$marker"
    okay "NvChad starter ${NVCHAD_COMMIT:0:7} verificado"
  fi

  # Bajar plugins ahora, así nvim abre listo la primera vez.
  info "descargando plugins (puede tardar un par de minutos)…"
  retry 2 nvim --headless "+Lazy! sync" +qa >/dev/null 2>&1 || true
  if [[ ! -f $HOME/.local/share/nvim/base46/defaults ]]; then
    nvim --headless "+lua require('base46').load_all_highlights()" +qa >/dev/null 2>&1 || true
  fi
  if [[ -d $HOME/.local/share/nvim/lazy/NvChad && -f $HOME/.local/share/nvim/base46/defaults ]]; then
    okay "plugins instalados"
  else
    warn "no se terminaron de bajar los plugins: se completan solos al abrir nvim por primera vez."
  fi
}

# ======================================================================
preflight
(( DO_TMUX )) && install_tmux
(( DO_NVIM )) && install_nvim

printf '\n%s[+] listo.%s\n' "$C_OK$C_B" "$C_0"
(( DO_TMUX )) && cat <<EOF

  tmux: prefijo ctrl+a (o ctrl+b). Editá ~/.config/tmux/tmux.conf.local y recargá con prefijo + r.
EOF
(( DO_NVIM )) && cat <<EOF

  nvim: espacio + th = temas, espacio + ff = buscar archivos, espacio + fw = buscar texto,
        ctrl+n = árbol de archivos, :MasonInstallAll = instalar herramientas de lenguaje.
EOF
[[ -d $BACKUP ]] && printf '\n  Configuración anterior respaldada en %s\n' "$BACKUP"
exit 0
