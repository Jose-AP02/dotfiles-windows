# dotfiles-windows

Mi Windows 11 con el flujo de mi Arch (bspwm + sxhkd + polybar), sin perder el Windows de siempre. Colores Tokyo Night.

![Escritorio de desarrollo con tres terminales repartidas](capturas/desarrollo.jpg)

<!-- Vídeo: pendiente. -->

| En Arch | Aquí | Config |
|---|---|---|
| bspwm | [Komorebi](https://github.com/LGUG2Z/komorebi) | `komorebi/` |
| sxhkd | [AutoHotkey v2](https://www.autohotkey.com/) | `ahk/` |
| polybar | [YASB](https://github.com/amnweb/yasb) | `yasb/` |
| zsh + powerlevel10k | PowerShell 7 + [Oh My Posh](https://ohmyposh.dev/) | `powershell/`, `ohmyposh/` |
| alacritty | Windows Terminal | `windows-terminal/` |

## La idea

Hay dos escritorios:

1. **normal**: ventanas flotantes e iconos a la vista. Es el Windows de siempre.
2. **desarrollo**: las ventanas se reparten solas (BSP) y los iconos se ocultan.

Cada aplicación se queda en el escritorio donde la abres, y cada escritorio tiene su fondo.

## Qué incluye

### Ayuda de atajos

**Alt+F1**, o clic en el **?** de la barra. El texto se edita en `ahk/ayuda.txt`.

![Ventana con todos los atajos](capturas/ayuda.jpg)

### Galería de fondos

**Win+Mayús+F**, o clic en el icono de la imagen. Muévete con las flechas y pulsa Enter: el fondo se queda en el escritorio en el que estás, y el otro conserva el suyo.

![Galería de fondos sobre el escritorio](capturas/galeria.jpg)

### Barra a tu gusto, sin tocar código

Clic derecho en el **?** y marca lo que quieras ver. Wifi, volumen, batería y hora vienen quitados porque ya salen en la barra de Windows.

![Ventana con casillas para configurar la barra](capturas/configurar.jpg)

## Instalación

Necesitas Windows 11, `winget` y `git`. Las configs cuentan con que el repo esté en tu carpeta de usuario:

```powershell
git clone https://github.com/Jose-AP02/dotfiles-windows "$HOME\dotfiles-windows"
cd "$HOME\dotfiles-windows"
```

Mira primero qué haría, sin tocar nada:

```powershell
powershell -ExecutionPolicy Bypass -File .\instalar.ps1 -Simular
```

E instala:

```powershell
powershell -ExecutionPolicy Bypass -File .\instalar.ps1
```

Qué hace, en orden:

1. Instala los programas que falten. Komorebi y YASB van a `Archivos de programa`, así que Windows pide permiso de administrador.
2. Instala la fuente JetBrainsMono Nerd Font y el módulo PSFzf.
3. Descarga la colección de fondos y pone uno en cada escritorio.
4. Crea las variables de usuario `KOMOREBI_CONFIG_HOME` y `YASB_CONFIG_HOME`.
5. Añade una línea a tu perfil de PowerShell 7.
6. Sustituye la config de Windows Terminal y guarda una copia de la tuya al lado.
7. Crea los accesos directos de Inicio.

Al terminar, cierra sesión y vuelve a entrar.

## Paseo rápido

1. **Win+2** te lleva a "desarrollo": cambia el fondo, se van los iconos y la barra marca el escritorio.
2. **Win+Enter** abre una terminal. Ábrela otra vez y verás cómo se reparten el espacio.
3. **Win+flechas** mueve el foco entre ellas.
4. En la terminal, escribe `cd ` y pulsa **Tab** para elegir con fzf. **Ctrl+R** busca en el historial.
5. Escribe `y` para abrir yazi. Al salir con `q` te quedas en esa carpeta.
6. **Win+Mayús+F** abre la galería: elige un fondo para este escritorio.
7. **Win+W** cierra la pestaña, o la ventana si no tiene pestañas.
8. **Win+1** te devuelve al Windows de siempre. Si te pierdes, **Alt+F1**.

## Atajos

| Atajo | Qué hace |
|---|---|
| Win+1 / Win+2 | Ir a normal / desarrollo |
| Win+Ctrl+←/→ | Escritorio anterior / siguiente |
| Ctrl+Alt+RePág/AvPág | Lo mismo, para un gesto de 4 dedos del touchpad |
| Win+flechas | Mover el foco (solo en desarrollo) |
| Win+Enter | Terminal |
| Win+W | Cerrar pestaña o ventana |
| Win+Mayús+F | Galería de fondos |
| Alt+F1 | Ayuda de atajos |
| Win+º | Terminal desplegable, con otra ya abierta |

En la terminal: `ls`, `ll`, `la`, `lt` (eza), `cat` (bat), `z carpeta` (zoxide), `lg` (lazygit), `y` (yazi).

## Cambiar cosas

- **Fondos:** copia los tuyos en `wallpapers/` y saldrán en la galería. Para usar otra carpeta, cambia `image_path` en `yasb/config.yaml`.
- **Colección:** las direcciones están en `wallpapers/coleccion.txt`. Añade o quita líneas y ejecuta `wallpapers/descargar.ps1`.
- **Barra:** clic derecho en el **?**. Para más detalle, `yasb/config.yaml` y `yasb/styles.css`, que se recargan al guardar.
- **Letra de la terminal:** `font.size` en `windows-terminal/settings.json`, o Ctrl+rueda para un momento.
- **Atajos:** `ahk/komorebi.ahk`. Ábrelo otra vez para recargarlo.
- **Una aplicación te sigue de un escritorio a otro:** Komorebi no la gestiona. Añádela a `layered_applications` en `komorebi/komorebi.json`. El nombre distingue mayúsculas y debe ser el que ve Windows (`claude.exe`, no `Claude.exe`).
- **La temperatura de la GPU marca 0°:** cambia `gpu_index` en `yasb/config.yaml`.
- **Iconos del escritorio:** copia `escritorio/orden.ejemplo.txt` como `orden.txt`, pon los tuyos y ejecuta `escritorio/iconos.ps1`.

## Deshacer

```powershell
powershell -ExecutionPolicy Bypass -File .\instalar.ps1 -Quitar
```

Quita el arranque, las variables y la línea del perfil. Los programas se quedan: se desinstalan con `winget uninstall`.

## Créditos

- `komorebi/applications.json` viene de [komorebi-application-specific-configuration](https://github.com/LGUG2Z/komorebi-application-specific-configuration).
- Colores de [Tokyo Night](https://github.com/folke/tokyonight.nvim). La ayuda y el selector de fondos se inspiran en los [dotfiles de gh0stzk](https://github.com/gh0stzk/dotfiles).
- Los fondos no están en el repo: se descargan de [aesthetic-wallpapers](https://github.com/D3Ext/aesthetic-wallpapers) y [TokyoNight-Wallpapers](https://codeberg.org/juna-lab/TokyoNight-Wallpapers). Los derechos son de sus autores. Si uno es tuyo y no quieres que salga, abre un issue y lo quito.
