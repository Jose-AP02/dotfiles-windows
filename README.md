# dotfiles-windows

Dos escritorios en Windows 11: uno normal y otro que coloca las ventanas solo. Con una barra de datos arriba, atajos de teclado, fondos fáciles de cambiar y colores Tokyo Night.

Es el flujo de mi Arch Linux llevado a Windows.

![Escritorio de desarrollo con tres terminales repartidas](capturas/desarrollo.jpg)

<!-- Vídeo: pendiente. -->

## La idea

Hay dos escritorios:

1. **normal**: ventanas flotantes e iconos a la vista, como el Windows de siempre. Solo cambian [algunos atajos](#atajos).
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

Clic derecho en el **?** y marca lo que quieras ver. Wifi, volumen, batería y hora vienen quitados porque ya salen en la barra de Windows. Abajo eliges la animación al llevar una ventana al otro escritorio: normal, agujero negro o ninguna.

![Ventana de ajustes de la barra y la animación](capturas/configurar.jpg)

### Uso de Claude en la barra

Si usas [Claude Code](https://claude.com/claude-code), el robot naranja enseña cuánto llevas del límite de 5 horas. Con clic derecho pasa al semanal, y con clic salen los dos y cuándo se reinician.

![Menú con los límites de Claude, con datos de ejemplo](capturas/claude.jpg)

*Datos de ejemplo.*

Viene con YASB, que lee la sesión de Claude Code de tu equipo y pregunta solo a Anthropic. En este repo no hay ninguna clave. Si no tienes sesión iniciada, el instalador quita la pastilla.

### Terminal desplegable

**Win+ñ** saca una terminal encima de lo que tengas, en cualquier escritorio. La misma tecla la esconde, y lo que estuviera en marcha sigue. Es el *scratchpad* de bspwm.

![Terminal desplegable sobre el escritorio de desarrollo](capturas/desplegable.jpg)

### Con qué está hecho

| En Arch | Aquí | Config |
|---|---|---|
| bspwm | [Komorebi](https://github.com/LGUG2Z/komorebi) | `komorebi/` |
| sxhkd | [AutoHotkey v2](https://www.autohotkey.com/) | `ahk/` |
| polybar | [YASB](https://github.com/amnweb/yasb) | `yasb/` |
| zsh + powerlevel10k | PowerShell 7 + [Oh My Posh](https://ohmyposh.dev/) | `powershell/`, `ohmyposh/` |
| alacritty | Windows Terminal | `windows-terminal/` |

## Instalación

Necesitas Windows 11, `winget` (instala programas; viene con Windows) y `git` (descarga el proyecto). Abre **PowerShell** desde el menú Inicio y comprueba que los tienes:

```powershell
winget --version
git --version
```

Cada uno debe responder con un número. Si falta `git`, instálalo y abre otra ventana de PowerShell:

```powershell
winget install --id Git.Git -e
```

Si falta `winget`, instala "Instalador de aplicación" desde Microsoft Store.

> [!NOTE]
> Komorebi es gratis para uso personal, pero **no para usarlo en el trabajo**: necesita una [licencia comercial](https://lgug2z.com/software/komorebi). El instalador acepta por ti las condiciones de los programas que descarga con `winget`.

Descarga el proyecto. Tiene que estar en tu carpeta de usuario:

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
3. Descarga la colección de fondos (32 imágenes, unos 18 MB) y pone uno en cada escritorio. Guarda una copia del tuyo.
4. Crea las variables de usuario `KOMOREBI_CONFIG_HOME` y `YASB_CONFIG_HOME`. Si ya las tenías, guarda su valor.
5. Añade una línea a tu perfil de PowerShell 7. Esa línea cambia el prompt, los colores, Tab, las flechas, Ctrl+R y Ctrl+T, y sustituye `ls` y `cat`. Lo que pongas después de ella manda sobre lo mío.
6. Sustituye la config de Windows Terminal. La tuya queda en `.antes\terminal.json`.
7. Ajusta la barra si solo tienes una gráfica o no usas Claude Code.
8. Crea los accesos directos de Inicio.

Al terminar, cierra sesión y vuelve a entrar.

### Si algo falla

Puedes repetir el instalador las veces que quieras: se salta lo que ya está.

- **Un programa no se instala:** repite. Si sigue igual, prueba `winget install --id NOMBRE -e` con el nombre que sale en el aviso.
- **Dice "Instalación incompleta":** falta el programa que nombra. Instálalo y repite.
- **No van los atajos o no sale la barra:** cierra sesión y vuelve a entrar.
- **Dice "Clona el repo en...":** la carpeta está en otro sitio. Muévela a la ruta que indica.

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

Funcionan en los dos escritorios, salvo Win+flechas.

| Atajo | Qué hace | Lo que hacía en Windows |
|---|---|---|
| Win+1 / Win+2 | Ir a normal / desarrollo | Abrir la 1.ª o 2.ª app de la barra de tareas |
| Win+Ctrl+←/→ | Escritorio anterior / siguiente | Cambiar de escritorio virtual |
| Win+Mayús+1 / 2 | Llevar la ventana a normal / desarrollo | Abrir otra ventana de la 1.ª o 2.ª app de la barra de tareas |
| Ctrl+Alt+RePág/AvPág | Lo mismo, para un gesto de 4 dedos del touchpad | |
| Win+flechas | Mover el foco (solo en desarrollo) | Acoplar ventanas |
| Win+Enter | Terminal | |
| **Win+W** | **Cerrar** pestaña o ventana | Abrir los widgets |
| Win+Mayús+F | Galería de fondos | |
| Alt+F1 | Ayuda de atajos | |
| Win+ñ | Sacar o esconder la terminal desplegable (la tecla a la derecha de la L) | |

También puedes arrastrar una ventana hasta "normal" o "desarrollo" en la barra y soltarla: se va allí y tú te quedas donde estás. La animación se cambia con clic derecho en el **?**.

En la terminal: `ls`, `ll`, `la`, `lt` (eza), `cat` (bat), `z carpeta` (zoxide), `lg` (lazygit), `y` (yazi).

## Cambiar cosas

- **Fondos:** copia los tuyos en `wallpapers/` y saldrán en la galería. Para usar otra carpeta, cambia `image_path` en `yasb/config.yaml`.
- **Colección:** las direcciones están en `wallpapers/coleccion.txt`. Añade o quita líneas y ejecuta `wallpapers/descargar.ps1`.
- **Barra:** clic derecho en el **?**. Para más detalle, `yasb/config.yaml` y `yasb/styles.css`, que se recargan al guardar.
- **Letra de la terminal:** en Windows Terminal, Configuración > Valores predeterminados > Apariencia. Con Ctrl+rueda la cambias solo un momento.
- **Dibujo al abrir la terminal:** sale uno al azar de `fastfetch/logos/`. Borra los que no quieras; si dejas uno, queda fijo. En ventanas estrechas salen solo los datos.
- **Tus alias y funciones:** en `powershell/local.ps1`. Git lo ignora.
- **Fundido al cambiar de escritorio:** `DuracionFundido` en `ahk/transicion.ahk`, en milisegundos; con 0 se quita. Sale con los atajos y al hacer clic en la barra, con un solo monitor.
- **Atajos:** `ahk/komorebi.ahk`. Ábrelo otra vez para recargarlo.
- **Una aplicación te sigue de un escritorio a otro:** Komorebi no la gestiona. Añádela a `layered_applications` en `komorebi/komorebi.json`. El nombre distingue mayúsculas y debe ser el que ve Windows (`claude.exe`, no `Claude.exe`).
- **Temperatura:** es la del procesador, leída del sensor de la placa. Si tu equipo no lo tiene, la pastilla no sale.
- **Terminal desplegable:** el tamaño está al principio de `ahk/desplegable.ahk`.
- **Uso de la gráfica:** viene quitado; márcalo con clic derecho en el **?**. Si no es la gráfica que quieres, cambia `gpu_index` en `yasb/config.yaml` por 0 o 1. No muestra la temperatura porque las NVIDIA de portátil dan un número falso cuando están dormidas.
- **Iconos del escritorio:** copia `escritorio/orden.ejemplo.txt` como `orden.txt`, pon los tuyos y ejecuta `escritorio/iconos.ps1`. La primera vez guarda cómo estaban: `iconos.ps1 -Restaurar` los devuelve.

## Deshacer

```powershell
powershell -ExecutionPolicy Bypass -File .\instalar.ps1 -Quitar
```

Quita el arranque y la línea del perfil, y devuelve tus variables y tu config de Windows Terminal. Después cierra sesión para que se pare todo.

**No borres la carpeta del proyecto antes de quitarlo**: tus copias están dentro, en `.antes`. Ahí queda también tu fondo anterior (`fondo.jpg`), que tienes que volver a poner tú.

Se quedan los programas, la fuente JetBrainsMono, el módulo PSFzf y los fondos descargados. Para desinstalar un programa, usa `winget uninstall --id NOMBRE -e` con uno de estos:

```text
LGUG2Z.komorebi            AutoHotkey.AutoHotkey      AmN.yasb
Microsoft.WindowsTerminal  Microsoft.PowerShell       JanDeDobbeleer.OhMyPosh
junegunn.fzf               eza-community.eza          sharkdp.bat
ajeetdsouza.zoxide         sxyazi.yazi                JesseDuffield.lazygit
Fastfetch-cli.Fastfetch
```

Algunos quizá ya los tenías. Para saberlo, guarda la salida de `-Simular` antes de instalar: los marca con "ya está".

## Licencia y créditos

Mi parte tiene licencia [MIT](LICENSE). No cubre lo que es de otros:

- `komorebi/applications.json` viene de [komorebi-application-specific-configuration](https://github.com/LGUG2Z/komorebi-application-specific-configuration), también MIT, de su autor.
- Colores de [Tokyo Night](https://github.com/folke/tokyonight.nvim). La ayuda y el selector de fondos se inspiran en los [dotfiles de gh0stzk](https://github.com/gh0stzk/dotfiles).
- Los fondos no están en el repo: se descargan de [aesthetic-wallpapers](https://github.com/D3Ext/aesthetic-wallpapers) y [TokyoNight-Wallpapers](https://codeberg.org/juna-lab/TokyoNight-Wallpapers). Los derechos son de sus autores. Si uno es tuyo y no quieres que salga, abre un issue y lo quito.
