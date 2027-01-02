# Equivalente a .zshrc. Lo carga Documents\PowerShell\Microsoft.PowerShell_profile.ps1

$dot = Split-Path $PSScriptRoot
function Test-Cmd($n) { [bool](Get-Command $n -CommandType Application -ErrorAction Ignore) }

# --- Prompt (como powerlevel10k) ---
if (Test-Cmd oh-my-posh) {
    oh-my-posh init pwsh --config "$dot\ohmyposh\tokyonight.omp.json" | Invoke-Expression
}

# --- Autocompletado y colores (zsh-autosuggestions + zsh-syntax-highlighting) ---
# Solo en una consola real: PSReadLine falla si la salida va a un archivo.
if ((Get-Module PSReadLine) -and -not [Console]::IsOutputRedirected) {
    Set-PSReadLineOption -PredictionSource History -PredictionViewStyle InlineView
    Set-PSReadLineOption -HistoryNoDuplicates -HistorySearchCursorMovesToEnd -BellStyle None
    Set-PSReadLineOption -Colors @{
        Command          = '#7aa2f7'
        Parameter        = '#bb9af7'
        Operator         = '#89ddff'
        String           = '#9ece6a'
        Variable         = '#7dcfff'
        Number           = '#ff9e64'
        Keyword          = '#bb9af7'
        Comment          = '#565f89'
        Error            = '#f7768e'
        InlinePrediction = '#565f89'
    }

    Set-PSReadLineKeyHandler -Chord Tab       -Function MenuComplete           # menú navegable
    Set-PSReadLineKeyHandler -Chord UpArrow   -Function HistorySearchBackward  # busca por lo ya escrito
    Set-PSReadLineKeyHandler -Chord DownArrow -Function HistorySearchForward

    # fzf-tab: Tab filtra con fzf. Ctrl+R = historial, Ctrl+T = archivos.
    if ((Test-Cmd fzf) -and (Get-Module PSFzf -ListAvailable)) {
        $env:FZF_DEFAULT_OPTS = '--height 40% --layout reverse --border rounded ' +
            '--color=fg:#c0caf5,hl:#7dcfff,fg+:#c0caf5,bg+:#283457,hl+:#7dcfff,' +
            'border:#565f89,prompt:#7aa2f7,pointer:#f7768e,marker:#9ece6a,info:#e0af68'
        Import-Module PSFzf
        Set-PsFzfOption -PSReadlineChordReverseHistory 'Ctrl+r' -PSReadlineChordProvider 'Ctrl+t'
        Set-PSReadLineKeyHandler -Chord Tab -ScriptBlock { Invoke-FzfTabCompletion }
    }
}
# --- Herramientas ---
if (Test-Cmd eza) {
    Remove-Item Alias:ls -Force -ErrorAction Ignore
    function ls { eza --icons=auto --group-directories-first @args }
    function l  { eza --icons=auto --group-directories-first @args }
    function ll { eza -l --git --icons=auto --group-directories-first @args }
    function la { eza -la --git --icons=auto --group-directories-first @args }
    function lt { eza --tree --level=2 --icons=auto @args }
}
if (Test-Cmd bat) {
    $env:BAT_THEME = 'ansi'   # usa los colores de la terminal
    Remove-Item Alias:cat -Force -ErrorAction Ignore
    function cat  { if ($MyInvocation.ExpectingInput) { $input | bat --paging=never @args } else { bat --paging=never @args } }
    function catn { if ($MyInvocation.ExpectingInput) { $input | bat --paging=never --style=plain @args } else { bat --paging=never --style=plain @args } }
    Set-Alias catnl Get-Content
}
if (Test-Cmd lazygit) { Set-Alias lg lazygit }

# yazi: al salir con q te deja en la carpeta donde estabas
if (Test-Cmd yazi) {
    $env:YAZI_FILE_ONE = 'C:\Program Files\Git\usr\bin\file.exe'
    function y {
        $tmp = [IO.Path]::GetTempFileName()
        yazi @args --cwd-file="$tmp"
        $destino = Get-Content -LiteralPath $tmp -Encoding utf8
        if ($destino -and $destino -ne $PWD.Path) { Set-Location -LiteralPath $destino }
        Remove-Item -LiteralPath $tmp
    }
}

# Tus cosas, en powershell\local.ps1 (Git lo ignora)
if (Test-Path "$PSScriptRoot\local.ps1") { . "$PSScriptRoot\local.ps1" }

# zoxide va al final: engancha el prompt que ya puso Oh My Posh
if (Test-Cmd zoxide) { Invoke-Expression (& { (zoxide init powershell | Out-String) }) }

# Solo en Windows Terminal, no en scripts ni si la ventana es tan estrecha que no cabe
if ($env:WT_SESSION -and [Console]::WindowWidth -ge 36 -and -not [Console]::IsOutputRedirected -and (Test-Cmd fastfetch)) {
    # Un dibujo al azar en cada terminal: quita o añade archivos en fastfetch\logos
    $dibujo = Get-ChildItem "$dot\fastfetch\logos\*.ans" -ErrorAction Ignore | Get-Random
    $logo = if ([Console]::WindowWidth -lt 62) { '--logo', 'none' }   # estrecha: partiría el dibujo
    elseif ($dibujo) { '--logo-type', 'file-raw', '--logo', $dibujo.FullName }
    fastfetch -c "$dot\fastfetch\config.jsonc" @logo
    Remove-Variable dibujo, logo
}
