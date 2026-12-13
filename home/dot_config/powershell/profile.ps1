# Shared PowerShell profile (Windows), managed by chezmoi.
# Loaded from Documents\PowerShell\profile.ps1 and
# Documents\WindowsPowerShell\profile.ps1. Mirrors ~/.zshrc on macOS.
# Edit with `chezmoi edit ~/.config/powershell/profile.ps1`.

function Test-Command($name) { [bool](Get-Command $name -ErrorAction SilentlyContinue) }

# --- Environment Variables ---
$env:EDITOR = 'nvim'
$env:VISUAL = 'nvim'
# Point Neovim (and other XDG-aware tools) at ~/.config instead of AppData\Local
if (-not $env:XDG_CONFIG_HOME) {
    $env:XDG_CONFIG_HOME = Join-Path $HOME '.config'
}

$localBin = Join-Path $HOME '.local\bin'
if ((Test-Path $localBin) -and (($env:PATH -split ';') -notcontains $localBin)) {
    $env:PATH = "$localBin;$env:PATH"
}

# --- Line editing, history, and autosuggestions (PSReadLine) ---
$psrl = Get-Module PSReadLine
if (-not $psrl) {
    $psrl = Get-Module -ListAvailable PSReadLine | Sort-Object Version -Descending | Select-Object -First 1
}
if ($psrl) {
    # Set Emacs mode first (changing EditMode resets key handlers)
    Set-PSReadLineOption -EditMode Emacs
    Set-PSReadLineOption -MaximumHistoryCount 32767 -HistoryNoDuplicates -HistorySaveStyle SaveIncrementally
    # Commands starting with a space are not saved (like zsh HIST_IGNORE_SPACE)
    Set-PSReadLineOption -AddToHistoryHandler { param($line) -not $line.StartsWith(' ') }

    # Inline history suggestions (zsh-autosuggestions equivalent; PSReadLine 2.1+)
    # Skipped when stdout is redirected or lacks virtual terminal support.
    if (-not [Console]::IsOutputRedirected) {
        try {
            if ($psrl.Version -ge [version]'2.2.0') {
                Set-PSReadLineOption -PredictionSource History -PredictionViewStyle InlineView
                # Catppuccin Mocha Overlay0 so predictions stay legible on dark backgrounds
                Set-PSReadLineOption -Colors @{ InlinePrediction = '#6C7086' }
            } elseif ($psrl.Version -ge [version]'2.1.0') {
                Set-PSReadLineOption -PredictionSource History
            }
        } catch {
            # Ignore when the host console does not support virtual terminal processing
        }
    }

    Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete
    Set-PSReadLineKeyHandler -Key UpArrow -Function HistorySearchBackward
    Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward
}

# --- Aliases ---
# PowerShell aliases cannot take arguments, so these are small functions.
# Remove built-in aliases that would hide them (gc = Get-Content,
# gp = Get-ItemProperty, gl = Get-Location, cat = Get-Content).
foreach ($name in 'gc', 'gp', 'gl', 'cat') {
    if (Test-Path "Alias:$name") { Remove-Item "Alias:$name" -Force }
}

# Easier navigation
function .. { Set-Location .. }
function ... { Set-Location ..\.. }

# Git shortcuts
function g { git @args }
function ga { git add @args }
function gc { git commit -m @args }
function gs { git status @args }
function gp { git push @args }
function gl { git log --oneline --graph --decorate @args }
function gdiff { git diff --no-index @args }

# Listing
if (Test-Command eza) {
    if (Test-Path 'Alias:ls') { Remove-Item 'Alias:ls' -Force }
    function ls { eza --icons=auto --group-directories-first @args }
    function ll { eza -la --icons=auto --group-directories-first --git @args }
    function la { eza -a --icons=auto --group-directories-first @args }
    function lt { eza --tree --level=2 --icons=auto --group-directories-first @args }
} else {
    function ll { Get-ChildItem -Force @args }
    function la { Get-ChildItem -Force @args }
}

# Modern replacements, only when installed
if (Test-Command nvim) { Set-Alias vi nvim }
if (Test-Command bat) { function cat { bat @args } } else { Set-Alias cat Get-Content }
if (Test-Command rg) { Set-Alias grep rg }
if (Test-Command fd) { Set-Alias find fd }
if (Test-Command btop4win) { Set-Alias top btop4win }

# --- Functions ---
# Create a directory and cd into it immediately
function mkcd($path) {
    New-Item -ItemType Directory -Force -Path $path | Out-Null
    Set-Location $path
}

# --- Key bindings (fzf) ---
if ($psrl -and (Test-Command fzf)) {
    # Ctrl+R: fuzzy command history search (mirrors fzf --zsh Ctrl+R)
    Set-PSReadLineKeyHandler -Chord 'Ctrl+r' -BriefDescription 'fzf history' -ScriptBlock {
        $historyPath = (Get-PSReadLineOption).HistorySavePath
        if (-not (Test-Path $historyPath)) { return }
        $line = $null
        $cursor = $null
        [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$cursor)

        $lines = [System.IO.File]::ReadAllLines($historyPath)
        $seen = New-Object 'System.Collections.Generic.HashSet[string]'
        $unique = New-Object 'System.Collections.Generic.List[string]'
        for ($i = $lines.Length - 1; $i -ge 0; $i--) {
            if (-not [string]::IsNullOrWhiteSpace($lines[$i]) -and $seen.Add($lines[$i])) {
                $unique.Add($lines[$i])
            }
        }

        $fzfArgs = @('--reverse', '--height=50%', '--no-sort', '--tiebreak=index')
        if ($line) { $fzfArgs += @('--query', $line) }
        $selected = $unique | fzf @fzfArgs
        [Microsoft.PowerShell.PSConsoleReadLine]::InvokePrompt()
        if ($selected) {
            [Microsoft.PowerShell.PSConsoleReadLine]::RevertLine()
            [Microsoft.PowerShell.PSConsoleReadLine]::Insert($selected)
        }
    }

    # Ctrl+T: fuzzy file picker inserted at cursor (mirrors fzf --zsh Ctrl+T)
    Set-PSReadLineKeyHandler -Chord 'Ctrl+t' -BriefDescription 'fzf files' -ScriptBlock {
        $items = if (Test-Command fd) {
            fd --hidden --follow --exclude .git | fzf --reverse --height=50% --multi
        } else {
            Get-ChildItem -Recurse -Name -ErrorAction SilentlyContinue | fzf --reverse --height=50% --multi
        }
        [Microsoft.PowerShell.PSConsoleReadLine]::InvokePrompt()
        if ($items) {
            $formatted = ($items | ForEach-Object {
                if ($_ -match "[\s']") { "'" + ($_ -replace "'", "''") + "'" } else { $_ }
            }) -join ' '
            [Microsoft.PowerShell.PSConsoleReadLine]::Insert($formatted)
        }
    }

    # Alt+C: fuzzy cd into a subdirectory (mirrors fzf --zsh Alt+C)
    Set-PSReadLineKeyHandler -Chord 'Alt+c' -BriefDescription 'fzf cd' -ScriptBlock {
        $fzfArgs = @('--reverse', '--height=50%')
        if (Test-Command eza) {
            $fzfArgs += @('--preview', 'eza -a --color=always --icons=always --group-directories-first {}')
        }
        $dir = if (Test-Command fd) {
            fd --type d --hidden --follow --exclude .git | fzf @fzfArgs
        } else {
            Get-ChildItem -Directory -Recurse -Name -ErrorAction SilentlyContinue | fzf @fzfArgs
        }
        if ($dir) {
            $escaped = $dir -replace "'", "''"
            [Microsoft.PowerShell.PSConsoleReadLine]::RevertLine()
            [Microsoft.PowerShell.PSConsoleReadLine]::Insert("Set-Location '$escaped'")
            [Microsoft.PowerShell.PSConsoleReadLine]::AcceptLine()
        } else {
            [Microsoft.PowerShell.PSConsoleReadLine]::InvokePrompt()
        }
    }

    # Ctrl+G: jump to a ghq-managed repository with fzf (with eza preview)
    if (Test-Command ghq) {
        Set-PSReadLineKeyHandler -Chord 'Ctrl+g' -BriefDescription 'ghq + fzf' -ScriptBlock {
            $root = (ghq root).Trim()
            if (-not (Test-Path $root)) { return }
            $fzfArgs = @('--reverse', '--height=50%')
            if (Test-Command eza) {
                $fzfArgs += @('--preview', 'eza -a --color=always --icons=always --group-directories-first {}')
            }
            Push-Location $root
            try {
                $repo = ghq list | fzf @fzfArgs
            } finally {
                Pop-Location
            }
            if ($repo) {
                $dir = (Join-Path $root $repo) -replace "'", "''"
                [Microsoft.PowerShell.PSConsoleReadLine]::RevertLine()
                [Microsoft.PowerShell.PSConsoleReadLine]::Insert("Set-Location '$dir'")
                [Microsoft.PowerShell.PSConsoleReadLine]::AcceptLine()
            } else {
                [Microsoft.PowerShell.PSConsoleReadLine]::InvokePrompt()
            }
        }
    }
}

# --- Tools and prompt ---
if (Test-Command zoxide) { Invoke-Expression (& { (zoxide init powershell | Out-String) }) }
if (Test-Command mise) { Invoke-Expression (& { (mise activate pwsh | Out-String) }) }
if (Test-Command starship) { Invoke-Expression (& starship init powershell) }
