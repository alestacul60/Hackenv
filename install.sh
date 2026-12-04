#!/usr/bin/env bash
# hackenv — entorno bspwm para pentesting en Kali Linux.
#
#   ./install.sh                instalación completa
#   ./install.sh --theme nord   elegir tema inicial (midnight, tokyonight, gruvbox, nord, redteam, phosphor)
#   ./install.sh --no-upgrade   no hacer apt full-upgrade
#   ./install.sh --force        rehacer todos los pasos aunque ya estén hechos
#   ./install.sh --yes          no preguntar nada (tampoco reiniciar)
#
# Si algo falla, corregí el problema y volvé a ejecutarlo: sigue desde el paso donde quedó.
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly SCRIPT_DIR
readonly HACKENV_VERSION="1.0.0"
readonly SHARE="/usr/local/share/hackenv"
readonly STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/hackenv"
readonly STATE_FILE="$STATE_DIR/install.state"
readonly LOG_FILE="$STATE_DIR/install.log"

# Versiones fijadas y verificadas (no se baja "lo último" a ciegas).
readonly NERDFONT_VERSION="v3.5.1"
readonly NERDFONT_SHA256="fa24da7de7cefe7766614d27762570b20453c852fc1d5b657111666df9a5e449"
readonly P10K_TAG="v1.21.0"
readonly P10K_COMMIT="50a35cc8d9f1488d18fb8aea6cddcfc31189cc9f"   # commit al que apunta el tag

# shellcheck source=lib/install-lib.sh
source "$SCRIPT_DIR/lib/install-lib.sh"

THEME="midnight"; UPGRADE=1; FORCE=0; ASSUME_YES=0; CURRENT_STEP="inicio"; SUDO_KEEPALIVE_PID=""

usage() { sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; }

while (( $# )); do
  case $1 in
    --theme)      THEME=${2:-}; shift 2 ;;
    --theme=*)    THEME=${1#*=}; shift ;;
    --no-upgrade) UPGRADE=0; shift ;;
    --force)      FORCE=1; shift ;;
    -y|--yes)     ASSUME_YES=1; shift ;;
    -h|--help)    usage; exit 0 ;;
    *) usage; die "opción desconocida: $1" ;;
  esac
done
[[ -f "$SCRIPT_DIR/themes/$THEME.theme" ]] || die "tema desconocido: $THEME"

on_error() {
  local code=$? line=$1 cmd=$2
  fail "falló el paso «$CURRENT_STEP» (línea $line, código $code): $cmd"
  fail "log completo: $LOG_FILE"
  fail "corregí el problema y volvé a ejecutar ./install.sh — retoma desde este paso."
  exit "$code"
}
cleanup() { [[ -n $SUDO_KEEPALIVE_PID ]] && kill "$SUDO_KEEPALIVE_PID" 2>/dev/null; return 0; }
trap 'on_error $LINENO "$BASH_COMMAND"' ERR
trap cleanup EXIT
trap 'echo; fail "cancelado por el usuario. Volvé a ejecutarlo para continuar."; exit 130' INT

# ======================================================================
preflight() {
  title "Chequeos previos"
  [[ $EUID -ne 0 ]] || die "no lo ejecutes como root: usá tu usuario normal (se pide sudo cuando hace falta)."
  command -v sudo >/dev/null || die "falta sudo."
  command -v apt-get >/dev/null || die "este instalador es para Kali / Debian (apt)."

  # os-release se lee en un subshell: define variables (VERSION, ID…) que no deben pisar las nuestras.
  local os_id os_like os_name
  os_id=$(. /etc/os-release 2>/dev/null; echo "${ID:-}")
  os_like=$(. /etc/os-release 2>/dev/null; echo "${ID_LIKE:-}")
  os_name=$(. /etc/os-release 2>/dev/null; echo "${PRETTY_NAME:-desconocido}")
  if [[ $os_id == kali ]]; then okay "sistema: $os_name"
  elif [[ " $os_like $os_id " == *" debian "* || $os_like == *ubuntu* ]]; then
    warn "sistema: $os_name — pensado para Kali, debería andar en derivados de Debian."
  else die "sistema no soportado: $os_name"; fi

  local free_mb
  free_mb=$(df -Pm "$HOME" | awk 'NR==2 {print $4}')
  (( free_mb > 2048 )) || die "poco espacio libre: ${free_mb} MB (hacen falta ~2 GB)."

  info "pidiendo permisos de sudo…"
  sudo -v || die "sudo es necesario."
  sudo_keepalive

  if ! retry 3 curl -fsS --max-time 15 -o /dev/null https://github.com; then
    die "no hay conexión a internet (github.com)."
  fi
  okay "conexión a internet"

  mkdir -p "$STATE_DIR"
  if [[ -f $STATE_FILE ]] && (( ! FORCE )); then
    info "instalación anterior detectada: se retoma (usá --force para empezar de cero)"
  fi
}

# ======================================================================
step_update() {
  repair_dpkg
  retry 3 apt_get update
  if (( UPGRADE )); then
    info "actualizando el sistema (puede tardar)…"
    retry 2 apt_get full-upgrade
  fi
}

step_packages() {
  install_packages required \
    bspwm sxhkd polybar picom rofi kitty feh dunst libnotify-bin \
    zsh zsh-autosuggestions zsh-syntax-highlighting fzf \
    xclip xdotool x11-xserver-utils i3lock \
    git curl unzip fontconfig file iproute2 procps psmisc util-linux python3 \
    flameshot pamixer
  install_packages optional \
    lsd bat i3lock-fancy scrub pavucontrol papirus-icon-theme imagemagick \
    ranger htop fastfetch tty-clock cmatrix
  # wmname ayuda a apps Java (Burp); en algunas distros viene dentro de suckless-tools
  command -v wmname >/dev/null || install_packages optional wmname
  command -v wmname >/dev/null || install_packages optional suckless-tools
}

step_vmtools() {
  local virt
  virt=$(systemd-detect-virt 2>/dev/null || echo none)
  case $virt in
    vmware)          install_packages optional open-vm-tools-desktop ;;
    oracle)          install_packages optional virtualbox-guest-x11 ;;
    kvm|qemu)        install_packages optional spice-vdagent ;;
    none)            info "hardware real: no hacen falta herramientas de VM" ;;
    *)               info "virtualización '$virt': sin herramientas extra" ;;
  esac
}

step_fonts() {
  local cache="$STATE_DIR/downloads" zip
  zip="$cache/Hack-$NERDFONT_VERSION.zip"
  mkdir -p "$cache"
  verify() { echo "$NERDFONT_SHA256  $zip" | sha256sum -c --status; }
  if [[ ! -f $zip ]] || ! verify; then
    rm -f "$zip"
    info "descargando Hack Nerd Font $NERDFONT_VERSION…"
    retry 3 curl -fL --max-time 300 -o "$zip.part" \
      "https://github.com/ryanoasis/nerd-fonts/releases/download/$NERDFONT_VERSION/Hack.zip"
    mv "$zip.part" "$zip"
  fi
  verify || { rm -f "$zip"; die "el checksum de la fuente no coincide (descarga corrupta o alterada)."; }
  okay "checksum verificado"
  sudo mkdir -p /usr/local/share/fonts/hackenv
  sudo unzip -oq "$zip" '*.ttf' -d /usr/local/share/fonts/hackenv
  sudo fc-cache -f >/dev/null
  # (sin "grep -q": con pipefail, el SIGPIPE de fc-list daría un falso error)
  [[ $(fc-list : family) == *"Hack Nerd Font"* ]] || die "la fuente no quedó registrada."
}

step_p10k() {
  local dir="$SHARE/powerlevel10k"
  if [[ -d $dir/.git ]] && [[ $(sudo git -C "$dir" rev-parse HEAD 2>/dev/null) == "$P10K_COMMIT" ]]; then
    info "powerlevel10k $P10K_TAG ya está"; return 0
  fi
  sudo rm -rf "$dir"
  sudo mkdir -p "$SHARE"
  retry 3 sudo git clone -q --depth 1 --branch "$P10K_TAG" https://github.com/romkatv/powerlevel10k.git "$dir"
  [[ $(sudo git -C "$dir" rev-parse HEAD) == "$P10K_COMMIT" ]] || die "powerlevel10k: el commit no coincide con el esperado."
  okay "powerlevel10k $P10K_TAG verificado"
}

step_system_files() {
  # Comandos y datos compartidos: de root, para que root también pueda usarlos sin riesgo.
  sudo install -d -m 755 "$SHARE" "$SHARE/themes" "$SHARE/zsh" "$SHARE/wallpapers"
  # solo archivos regulares (una carpeta suelta, como __pycache__, no rompe la instalación)
  find "$SCRIPT_DIR/bin" -maxdepth 1 -type f -exec sudo install -m 755 {} /usr/local/bin/ \;
  find "$SCRIPT_DIR/themes" -maxdepth 1 -type f -name '*.theme' -exec sudo install -m 644 {} "$SHARE/themes/" \;
  find "$SCRIPT_DIR/zsh" -maxdepth 1 -type f -exec sudo install -m 644 {} "$SHARE/zsh/" \;
  find "$SCRIPT_DIR/wallpapers" -maxdepth 1 -type f -exec sudo install -m 644 {} "$SHARE/wallpapers/" \;
  printf 'HACKENV_USER=%q\nHACKENV_HOME=%q\nHACKENV_VERSION=%q\n' "$USER" "$HOME" "$HACKENV_VERSION" |
    sudo tee /etc/hackenv.conf >/dev/null
  sudo chmod 644 /etc/hackenv.conf
}

step_user_config() {
  local backup d moved=0
  backup="$HOME/.cache/hackenv/backup-$(date +%Y%m%d-%H%M%S)"
  for d in bspwm sxhkd polybar picom kitty rofi; do
    if [[ -e $HOME/.config/$d ]]; then
      mkdir -p "$backup"; mv "$HOME/.config/$d" "$backup/"; moved=1
    fi
  done
  (( moved )) && info "configuración anterior movida a $backup"
  mkdir -p "$HOME/.config"
  cp -r "$SCRIPT_DIR"/config/* "$HOME/.config/"
  chmod +x "$HOME/.config/bspwm/bspwmrc"
  mkdir -p "$HOME/.config/hackenv" "$HOME/Pictures/Wallpapers" "$HOME/Pictures/Screenshots"
  find "$SCRIPT_DIR/wallpapers" -maxdepth 1 -type f -exec cp -n {} "$HOME/Pictures/Wallpapers/" \;
  touch "$HOME/.config/hackenv/target"
}

step_zsh() {
  local zsh_path stub
  zsh_path=$(command -v zsh)
  stub=$'# hackenv\n[[ -r /usr/local/share/hackenv/zsh/zshrc ]] && source /usr/local/share/hackenv/zsh/zshrc\n\n# --- tus personalizaciones debajo de esta línea ---\n'
  [[ -f $HOME/.zshrc ]] && ! grep -q 'hackenv/zsh/zshrc' "$HOME/.zshrc" && cp "$HOME/.zshrc" "$HOME/.zshrc.pre-hackenv"
  grep -q 'hackenv/zsh/zshrc' "$HOME/.zshrc" 2>/dev/null || printf '%s' "$stub" > "$HOME/.zshrc"
  # root tiene su propio .zshrc (de root). El original lo enlazaba al del usuario:
  # eso deja a root ejecutando un archivo que el usuario puede modificar.
  sudo test -f /root/.zshrc && ! sudo grep -q 'hackenv/zsh/zshrc' /root/.zshrc && sudo cp /root/.zshrc /root/.zshrc.pre-hackenv
  sudo grep -q 'hackenv/zsh/zshrc' /root/.zshrc 2>/dev/null || printf '%s' "$stub" | sudo tee /root/.zshrc >/dev/null
  [[ $(getent passwd "$USER" | cut -d: -f7) == "$zsh_path" ]] || sudo chsh -s "$zsh_path" "$USER"
  [[ $(getent passwd root | cut -d: -f7) == "$zsh_path" ]] || sudo chsh -s "$zsh_path" root
  # gitstatusd (estado de git en el prompt) se descargaría al abrir la primera terminal: lo bajamos ahora.
  local gs="$SHARE/powerlevel10k/gitstatus/install"
  retry 3 "$gs" >/dev/null 2>&1 || warn "no pude bajar gitstatusd: se bajará solo al abrir la primera terminal"
  retry 3 sudo -H "$gs" >/dev/null 2>&1 || true
}

step_theme() {
  hackenv theme "$THEME" --no-reload
  local first
  first=$(find "$HOME/Pictures/Wallpapers" -maxdepth 1 -name 'default.jpg' | head -n1)
  [[ -n $first ]] && setwall --init "$first"
  setwall --thumbs >/dev/null 2>&1 || true      # miniaturas del selector, así abre al instante
  return 0
}

step_session() {
  # bspwm como sesión por defecto en LightDM (el gestor de inicio de Kali).
  [[ -f /usr/share/xsessions/bspwm.desktop ]] || { warn "no está bspwm.desktop: elegí la sesión a mano"; return 0; }
  printf '[Desktop]\nSession=bspwm\n' > "$HOME/.dmrc"
  local acc="/var/lib/AccountsService/users/$USER"
  if [[ -d /var/lib/AccountsService/users ]]; then
    if sudo test -f "$acc"; then
      sudo sed -i -e '/^XSession=/d' -e '/^Session=/d' "$acc"
      sudo grep -q '^\[User\]' "$acc" || echo '[User]' | sudo tee -a "$acc" >/dev/null
      sudo sed -i '/^\[User\]/a Session=bspwm\nXSession=bspwm' "$acc"
    else
      printf '[User]\nSession=bspwm\nXSession=bspwm\n' | sudo tee "$acc" >/dev/null
    fi
  fi
}

step_verify() {
  hackenv doctor --install
}

# ======================================================================
main() {
  mkdir -p "$STATE_DIR"
  # todo lo que pasa queda en el log, además de en pantalla
  exec > >(tee -a "$LOG_FILE") 2>&1
  printf '\n===== hackenv %s — %s =====\n' "$HACKENV_VERSION" "$(date '+%F %T')" >> "$LOG_FILE"

  printf '%s\n  hackenv %s — entorno bspwm para pentesting%s\n' "$C_B" "$HACKENV_VERSION" "$C_0"
  preflight
  (( FORCE )) && rm -f "$STATE_FILE"

  run_step update       "Actualizar sistema"
  run_step packages     "Paquetes"
  run_step vmtools      "Herramientas de máquina virtual"
  run_step fonts        "Fuente Hack Nerd Font"
  run_step p10k         "Powerlevel10k"
  run_step system_files "Comandos y archivos del sistema"
  run_step user_config  "Configuración del usuario"
  run_step zsh          "Zsh"
  run_step theme        "Tema y fondo"
  run_step session      "Sesión por defecto"
  CURRENT_STEP="Verificación"
  title "Verificación"
  step_verify || warn "la verificación encontró problemas (ver arriba)."

  printf '\n%s[+] hackenv instalado.%s\n' "$C_OK$C_B" "$C_0"
  cat <<EOF

  Reiniciá y entrá con la sesión ${C_B}bspwm${C_0} (ya quedó por defecto).

  super + Enter        terminal          super + d          aplicaciones
  super + alt + w      elegir fondo      super + alt + t    elegir tema
  super + shift + r    reparar/recargar  super + x          menú de sesión

  Comandos: setwall, hackenv, settarget, extractPorts, whichsystem
  Log: $LOG_FILE
EOF
  if (( ! ASSUME_YES )) && [[ -t 0 ]]; then
    read -r -p $'\n¿Reiniciar ahora? [S/n] ' ans || ans=n
    [[ ${ans:-s} =~ ^[sSyY]$ ]] && sudo reboot
  fi
  return 0
}

main
