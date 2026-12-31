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

    # Ctrl+R: historial con fzf
    if (Test-Cmd fzf) {
        Set-PSReadLineKeyHandler -Chord Ctrl+r -ScriptBlock {
            $archivo = (Get-PSReadLineOption).HistorySavePath
            if (-not (Test-Path $archivo)) { return }
            $lineas = [IO.File]::ReadAllLines($archivo)
            [array]::Reverse($lineas)
            $elegida = $lineas | Select-Object -Unique | fzf --height 40% --layout reverse --no-sort
            [Microsoft.PowerShell.PSConsoleReadLine]::InvokePrompt()
            if ($elegida) {
                [Microsoft.PowerShell.PSConsoleReadLine]::RevertLine()
                [Microsoft.PowerShell.PSConsoleReadLine]::Insert($elegida)
            }
        }
    }
}

# --- Herramientas ---
if (Test-Cmd eza) {
    Remove-Item Alias:ls -Force -ErrorAction Ignore
    function ls { eza --icons=auto --group-directories-first @args }
    function ll { eza -l --git --icons=auto --group-directories-first @args }
    function la { eza -la --git --icons=auto --group-directories-first @args }
    function lt { eza --tree --level=2 --icons=auto @args }
}
if (Test-Cmd bat) { $env:BAT_THEME = 'ansi' }   # usa los colores de la terminal

# zoxide va al final: engancha el prompt que ya puso Oh My Posh
if (Test-Cmd zoxide) { Invoke-Expression (& { (zoxide init powershell | Out-String) }) }
