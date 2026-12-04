# shellcheck shell=bash
# shellcheck disable=SC2034  # CURRENT_STEP y SUDO_KEEPALIVE_PID los usa install.sh
# Funciones de apoyo del instalador de hackenv.

if [[ -t 1 ]]; then
  C_B=$'\e[1m'; C_OK=$'\e[32m'; C_ERR=$'\e[31m'; C_WARN=$'\e[33m'; C_INFO=$'\e[34m'; C_DIM=$'\e[2m'; C_0=$'\e[0m'
else
  C_B=; C_OK=; C_ERR=; C_WARN=; C_INFO=; C_DIM=; C_0=
fi

info()  { printf '%s[*]%s %s\n' "$C_INFO" "$C_0" "$*"; }
okay()  { printf '%s[+]%s %s\n' "$C_OK" "$C_0" "$*"; }
warn()  { printf '%s[!]%s %s\n' "$C_WARN" "$C_0" "$*"; }
fail()  { printf '%s[-]%s %s\n' "$C_ERR" "$C_0" "$*" >&2; }
die()   { fail "$*"; exit 1; }
title() { printf '\n%s━━ %s %s\n' "$C_B" "$*" "$C_0"; }

# retry N CMD... — reintenta con espera creciente (2s, 4s, 8s…). Para todo lo que toca la red.
retry() {
  local tries=$1 n=1 delay=2; shift
  until "$@"; do
    if (( n >= tries )); then fail "falló $n veces: $*"; return 1; fi
    warn "falló (intento $n/$tries), reintento en ${delay}s: $*"
    sleep "$delay"; n=$((n + 1)); delay=$((delay * 2))
  done
}

# apt sin preguntas, esperando el lock de dpkg si otro proceso lo tiene (ej. actualizaciones automáticas).
apt_get() {
  sudo env DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=a apt-get \
    -o DPkg::Lock::Timeout=600 \
    -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold \
    -y -q "$@"
}

# Si una instalación anterior se cortó (corte de luz, Ctrl+C, VM congelada) dpkg queda a medias.
repair_dpkg() {
  sudo env DEBIAN_FRONTEND=noninteractive dpkg --configure -a >/dev/null 2>&1 || true
  apt_get -f install >/dev/null 2>&1 || true
}

pkg_available() { [[ $(apt-cache policy "$1" 2>/dev/null | awk '/Candidate:/ {print $2}') =~ ^[^\(] ]]; }
pkg_installed() { [[ $(dpkg-query -W -f='${Status}' "$1" 2>/dev/null) == "install ok installed" ]]; }

# install_packages required|optional PKG... — instala en bloque; si falla, uno por uno.
# Los obligatorios que falten abortan; los opcionales solo avisan.
install_packages() {
  local kind=$1; shift
  local p want=() missing=() failed=()
  for p in "$@"; do
    pkg_installed "$p" && continue
    if pkg_available "$p"; then want+=("$p"); else missing+=("$p"); fi
  done
  if (( ${#want[@]} )); then
    info "instalando ($kind): ${want[*]}"
    if ! retry 3 apt_get install "${want[@]}"; then
      warn "la instalación en bloque falló; pruebo paquete por paquete"
      repair_dpkg
      for p in "${want[@]}"; do retry 2 apt_get install "$p" || failed+=("$p"); done
    fi
  fi
  missing+=("${failed[@]+"${failed[@]}"}")
  if (( ${#missing[@]} )); then
    if [[ $kind == required ]]; then die "no se pudieron instalar paquetes obligatorios: ${missing[*]}"; fi
    warn "opcionales no disponibles (se sigue igual): ${missing[*]}"
  fi
  return 0
}

# Pasos con estado: si el instalador se corta, la próxima vez sigue desde donde quedó.
step_done() { [[ -f $STATE_FILE ]] && grep -qxF "$1" "$STATE_FILE"; }
mark_done() { echo "$1" >> "$STATE_FILE"; }
run_step() {
  local name=$1 label=$2
  CURRENT_STEP=$label
  if (( ! FORCE )) && step_done "$name"; then
    printf '%s[=] %s (ya hecho)%s\n' "$C_DIM" "$label" "$C_0"; return 0
  fi
  title "$label"
  "step_$name"
  mark_done "$name"
  okay "$label: listo"
}

# Mantiene sudo vivo durante toda la instalación (las actualizaciones pueden tardar).
sudo_keepalive() {
  ( while kill -0 "$$" 2>/dev/null; do sudo -n true 2>/dev/null; sleep 45; done ) &
  SUDO_KEEPALIVE_PID=$!
}
