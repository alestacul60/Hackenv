# hackenv

Entorno **bspwm para pentesting en Kali Linux**, inspirado en el de S4vitar y en
[auto-bspwm](https://github.com/r1vs3c/auto-bspwm), rehecho desde cero con tres objetivos:

- **Estética limpia:** sin esquinas redondeadas, sin bordes marcados, compacto y legible.
- **No se rompe:** si algo se cae, se levanta solo; si algo falla al instalar, retoma donde quedó.
- **Fácil de cambiar:** 6 temas y un comando para el fondo de pantalla.

![temas](docs/temas.png)

---

## Instalación

En una **Kali recién instalada** (VM o física), con tu usuario normal (no root):

```bash
git clone <este-repo> hackenv     # o descomprimí el .zip
cd hackenv
./install.sh                      # 1. entorno bspwm
./extras.sh                       # 2. Oh My Tmux + Neovim con NvChad (opcional)
```

Los dos se pueden volver a ejecutar sin problema. `extras.sh` es independiente: podés correrlo
antes, después o no correrlo.

> **Nota — si falla en «Paquetes» con _«no se pudieron instalar paquetes obligatorios»_:**
> pasa en sistemas en español (u otro idioma que no sea inglés). El instalador lee la salida de
> `apt`, que sale traducida, y cree que paquetes como `bspwm`, `polybar` o `kitty` no existen,
> aunque sí estén en los repos de Kali. Se arregla ejecutándolo con el idioma en inglés:
>
> ```bash
> LC_ALL=C ./install.sh --no-upgrade
> ```
>
> El `--no-upgrade` evita repetir la actualización del sistema si ya se hizo. Solo cambia el
> idioma de los mensajes de esa ejecución, no el del sistema.

Opciones de `install.sh`:

| Opción | Qué hace |
|---|---|
| `--theme NOMBRE` | tema inicial: `midnight` (defecto), `tokyonight`, `gruvbox`, `nord`, `redteam`, `phosphor` |
| `--no-upgrade` | no hace `apt full-upgrade` (más rápido) |
| `--force` | rehace todos los pasos |
| `--yes` | no pregunta nada (tampoco reinicia) |

Al terminar, reiniciá y entrá con la sesión **bspwm** (queda por defecto).

**Si la instalación falla** (sin internet, corte de luz, Ctrl+C): corregí el problema y volvé a
ejecutar `./install.sh`. Sigue desde el paso donde quedó. El log completo queda en
`~/.local/state/hackenv/install.log`.

Opciones de `extras.sh`:

| Opción | Qué hace |
|---|---|
| `--solo-tmux` | solo Oh My Tmux |
| `--solo-nvim` | solo Neovim + NvChad |
| `--sin-node` | no instala `nodejs`/`npm` (algunos servidores de lenguaje no andarán) |
| `--force` | reinstala aunque ya esté |

---

## Extras: tmux y Neovim

`extras.sh` instala:

- **Oh My Tmux** ([gpakosz/.tmux](https://github.com/gpakosz/.tmux)), fijado a un commit
  verificado. El archivo principal es de root (`/usr/local/share/hackenv/oh-my-tmux`); tus cambios
  van en `~/.config/tmux/tmux.conf.local`. Prefijo: `ctrl + a` (o `ctrl + b`); recargar: prefijo + `r`.
- **Neovim con [NvChad](https://nvchad.com)** (starter fijado a un commit verificado) en
  `~/.config/nvim`, más `ripgrep`, `gcc`, `make` y `nodejs`/`npm`. Los plugins se bajan al instalar,
  así nvim abre listo. Requiere **Neovim 0.11 o superior**: si la versión del sistema es más vieja,
  el script se detiene y avisa.

| En nvim | Acción |
|---|---|
| `espacio + th` | elegir tema |
| `espacio + ff` / `espacio + fw` | buscar archivos / buscar texto |
| `ctrl + n` | árbol de archivos |
| `:MasonInstallAll` | instalar herramientas de lenguaje |

Si ya tenías configuración de tmux o nvim (incluido `~/.tmux.conf` y los datos de
`~/.local/share/nvim`), se mueve a `~/.cache/hackenv/backup-*`; no se borra nada.
A root no se le instala nada de esto.

---

## Atajos de teclado

`super` = tecla Windows.

### Lo más usado

| Atajo | Acción |
|---|---|
| `super + Enter` | terminal (kitty) |
| `super + d` | lanzador de aplicaciones |
| `alt + Tab` | cambiar de ventana |
| `super + w` / `super + shift + w` | cerrar / matar ventana |
| `super + 1…0` | ir al escritorio N |
| `super + shift + 1…0` | mandar ventana al escritorio N |
| `super + flechas` | mover el foco |
| `super + shift + flechas` | intercambiar ventanas |
| `super + alt + flechas` | redimensionar |
| `super + f` / `super + s` / `super + t` | pantalla completa / flotante / mosaico |
| `super + m` | alternar mosaico / monóculo |
| `super + shift + f` | Firefox |
| `super + shift + b` | Burp Suite |

### hackenv

| Atajo | Acción |
|---|---|
| `super + alt + w` | **elegir fondo** (selector con miniaturas) |
| `super + alt + shift + w` | fondo al azar |
| `super + alt + t` | elegir tema |
| `super + shift + r` | **recargar / reparar** barra, compositor, notificaciones y atajos |
| `super + ctrl + b` | mostrar / ocultar la barra |
| `super + x` | menú de sesión (bloquear, cerrar sesión, reiniciar, apagar) |
| `ctrl + alt + l` | bloquear pantalla |
| `super + Escape` | recargar atajos |
| `super + alt + r` / `super + alt + q` | reiniciar / salir de bspwm |

### Otros

| Atajo | Acción |
|---|---|
| `ctrl + shift + ↑ / ↓ / m` | volumen + / − / silencio |
| `Print` / `ctrl + Print` | captura completa / de una zona (en `~/Pictures/Screenshots`) |
| `super + ctrl + alt + flechas` | preseleccionar dónde abre la próxima ventana |
| `super + ctrl + {m,x,y,z}` | marcar / bloquear / fijar / privado |

En **kitty**: `ctrl + flechas` cambian entre paneles, `ctrl + shift + Enter` abre un panel en la
misma carpeta, `ctrl + shift + t` una pestaña, `ctrl + shift + z` maximiza el panel,
`F1`/`F2` y `F3`/`F4` copian y pegan en dos portapapeles extra.

---

## Comandos

### Fondo de pantalla: `setwall`

```bash
setwall                       # selector visual con miniaturas
setwall ~/Descargas/foto.jpg  # poner una imagen
setwall ~/Pictures/Raros      # una al azar de esa carpeta
setwall --random              # al azar de tu colección
setwall --next / --prev       # siguiente / anterior
setwall --mode fit            # fill (defecto) | fit | center | tile
setwall --add *.png           # copiar imágenes a tu colección
setwall --list                # ver la colección (* = actual)
setwall --current             # ruta del fondo actual
```

La colección está en `~/Pictures/Wallpapers`. El fondo se recuerda entre reinicios. Si borrás la
imagen, al iniciar se usa otra de la colección en lugar de quedar en negro. Una imagen inválida
nunca pisa la configuración que funciona.

### Entorno: `hackenv`

```bash
hackenv theme                 # selector de tema
hackenv theme nord            # aplicar un tema (en vivo, sin reiniciar)
hackenv theme --list
hackenv reload                # relanzar barra, compositor, notificaciones, atajos
hackenv doctor                # diagnóstico completo
hackenv doctor --fix          # diagnóstico + reparación automática
hackenv status                # qué está corriendo
hackenv logs [polybar|picom|sxhkd|dunst|watchdog]
hackenv compositor auto|glx|xrender|off
```

**Temas propios:** copiá uno de `/usr/local/share/hackenv/themes/` a
`~/.config/hackenv/themes/mitema.theme`, cambiá los colores y corré `hackenv theme mitema`.

### Pentesting

| Comando | Qué hace |
|---|---|
| `settarget IP [NOMBRE]` | muestra la víctima en el centro de la barra (anda como usuario y como root) |
| `settarget` | muestra el objetivo actual |
| `cleartarget` | lo borra |
| `extractPorts ARCHIVO` | lee un `nmap -oG` y copia los puertos abiertos al portapapeles |
| `mkt` | crea `nmap/ content/ exploits/ scripts/` |
| `whichsystem IP` | adivina el SO por el TTL (`whichSystem.py` también funciona) |
| `rmk ARCHIVO` | borrado seguro (`scrub` + `shred`), pide confirmación (`-f` para no) |
| `fzf-lovely` | buscador de archivos con vista previa |

En la barra, un **clic** sobre la IP local, la IP de la VPN o el objetivo **la copia al
portapapeles**. La VPN se detecta sola (`tun*`, `wg*`, `tap*`, `ppp*`): HTB, THM, OpenVPN o WireGuard.

En la terminal: `esc esc` agrega `sudo` al comando, `ctrl + r` busca en el historial con fzf, y el
prompt muestra la IP de la VPN, el código de error y cuánto tardó el último comando.

---

## Qué pasa si algo se rompe

Un **watchdog** vigila sxhkd, polybar, picom y dunst cada 3 segundos:

- Si uno se cae, lo vuelve a levantar.
- Si se cae 5 veces en 2 minutos:
  - **picom** (compositor) baja a un modo más seguro: `glx → xrender → apagado`. El escritorio sigue
    funcionando; te avisa con una notificación. Para reactivarlo: `hackenv compositor auto`.
  - **el resto**: te avisa, espera un minuto y vuelve a intentar.
- Si cambiás de monitor o se desconecta uno, la barra se relanza sola.

Si algo se ve raro: **`super + shift + r`** o **`hackenv doctor --fix`**.

En máquinas virtuales picom usa `xrender` (estable); en hardware real usa `glx` (más fluido).

---

## Diferencias con auto-bspwm

| | auto-bspwm | hackenv |
|---|---|---|
| Instalación | compila bspwm, sxhkd, polybar y picom desde la rama principal | paquetes de Kali (más rápido, sin builds que se rompen) |
| Si falla a mitad | hay que empezar de cero | retoma desde el paso que falló |
| Descargas | Oh My Zsh con `curl \| sh` como root | fuente y powerlevel10k fijados a una versión, con checksum / commit verificados |
| Íconos | Nerd Fonts v2 (varios salen como cuadrados en v3) | Nerd Fonts v3, verificados uno por uno |
| Kitty | fuente mal escrita (`HackNerdFonts`) | `Hack Nerd Font Mono` |
| Root | su `.zshrc` es un enlace al del usuario (root ejecuta un archivo editable por el usuario) | archivos propios de root |
| Borrados | `rm -rf ~/tools` y `rm -rf $(pwd)` | no borra nada tuyo; lo anterior queda en `~/.cache/hackenv/backup-*` |
| Procesos caídos | quedan caídos | watchdog con reinicio y degradación |
| Temas | 12 temas de polybar copiados, se usa uno | 6 temas que cambian barra, terminal, bordes, rofi y notificaciones a la vez |
| Fondo | fijo en `bspwmrc` | `setwall` con selector visual y persistencia |

---

## Archivos

```
/usr/local/bin/                 hackenv, setwall, settarget, extractPorts, … (de root)
/usr/local/share/hackenv/       temas, zsh, fondos, powerlevel10k, oh-my-tmux
/etc/hackenv.conf               usuario de la sesión (para que settarget funcione como root)
~/.config/{bspwm,sxhkd,polybar,picom,kitty,rofi}/
~/.config/tmux/                 Oh My Tmux (extras.sh); tus cambios en tmux.conf.local
~/.config/nvim/                 NvChad (extras.sh)
~/.config/hackenv/              tema actual, colores generados, fondo, objetivo
~/.cache/hackenv/               logs y miniaturas
~/.zshrc                        hace source del zshrc compartido; tus cambios van debajo
```

Para personalizar el prompt: `cp /usr/local/share/hackenv/zsh/p10k.zsh ~/.p10k.zsh` y editalo
(o `p10k configure`).

Los fondos de pantalla son originales de este proyecto (`tools/make_wallpapers.py` los regenera).
