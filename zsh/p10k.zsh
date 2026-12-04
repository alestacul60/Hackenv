# hackenv — prompt plano (sin separadores redondeados) basado en el estilo "lean" de powerlevel10k.
# Usa solo los colores 0-15 de la terminal, así cambia junto con 'hackenv theme'.
#
#   [ícono] ~/HTB/maquina  main            ✘ 1  3s  10.10.14.7  root@kali
#   ❯ _
#
# Los prompts anteriores se compactan a "❯ comando" (transient prompt) para ahorrar espacio.
# Para personalizarlo: copiá este archivo a ~/.p10k.zsh y editalo.

source /usr/local/share/hackenv/powerlevel10k/config/p10k-lean-8colors.zsh

() {
  emulate -L zsh -o extended_glob

  typeset -g POWERLEVEL9K_LEFT_PROMPT_ELEMENTS=(
    os_icon dir vcs
    newline
    prompt_char
  )
  typeset -g POWERLEVEL9K_RIGHT_PROMPT_ELEMENTS=(
    status command_execution_time background_jobs
    vpn_ip context
    newline
  )

  typeset -g POWERLEVEL9K_MODE=nerdfont-v3
  typeset -g POWERLEVEL9K_ICON_PADDING=none
  typeset -g POWERLEVEL9K_PROMPT_ADD_NEWLINE=true
  typeset -g POWERLEVEL9K_MULTILINE_FIRST_PROMPT_GAP_CHAR=' '
  typeset -g POWERLEVEL9K_TRANSIENT_PROMPT=always
  typeset -g POWERLEVEL9K_INSTANT_PROMPT=quiet

  typeset -g POWERLEVEL9K_OS_ICON_FOREGROUND=4
  typeset -g POWERLEVEL9K_DIR_FOREGROUND=4
  typeset -g POWERLEVEL9K_DIR_SHORTENED_FOREGROUND=8
  typeset -g POWERLEVEL9K_DIR_ANCHOR_FOREGROUND=12
  typeset -g POWERLEVEL9K_DIR_ANCHOR_BOLD=true
  typeset -g POWERLEVEL9K_SHORTEN_STRATEGY=truncate_to_unique
  typeset -g POWERLEVEL9K_DIR_MAX_LENGTH=60

  typeset -g POWERLEVEL9K_PROMPT_CHAR_OK_{VIINS,VICMD,VIVIS,VIOWR}_FOREGROUND=4
  typeset -g POWERLEVEL9K_PROMPT_CHAR_ERROR_{VIINS,VICMD,VIVIS,VIOWR}_FOREGROUND=1

  typeset -g POWERLEVEL9K_STATUS_OK=false
  typeset -g POWERLEVEL9K_STATUS_ERROR=true
  typeset -g POWERLEVEL9K_COMMAND_EXECUTION_TIME_THRESHOLD=2
  typeset -g POWERLEVEL9K_COMMAND_EXECUTION_TIME_FOREGROUND=3

  # IP de la VPN (tun0 de HTB/THM, wireguard…): útil para el LHOST
  typeset -g POWERLEVEL9K_VPN_IP_FOREGROUND=2
  typeset -g POWERLEVEL9K_VPN_IP_INTERFACE='(tun|tap|wg|ppp)[0-9]*'
  typeset -g POWERLEVEL9K_VPN_IP_SHOW_ALL=false

  # usuario@host solo cuando importa: root (en rojo) o por SSH
  typeset -g POWERLEVEL9K_CONTEXT_ROOT_FOREGROUND=1
  typeset -g POWERLEVEL9K_CONTEXT_{REMOTE,REMOTE_SUDO}_FOREGROUND=3
  typeset -g POWERLEVEL9K_CONTEXT_{DEFAULT,SUDO}_{CONTENT,VISUAL_IDENTIFIER}_EXPANSION=

  (( ! $+functions[p10k] )) || p10k reload
}
