# Shared PowerShell profile (Windows), managed by chezmoi.
# Loaded from Documents\PowerShell\profile.ps1 and
# Documents\WindowsPowerShell\profile.ps1. Mirrors ~/.zshrc on macOS.
# Edit with `chezmoi edit ~/.config/powershell/profile.ps1`.

function Test-Command($name) { [bool](Get-Command $name -ErrorAction SilentlyContinue) }

# --- Environment Variables ---
$env:EDITOR = 'vim'
$env:VISUAL = 'vim'

# --- History ---
if (Get-Module -ListAvailable PSReadLine) {
    Set-PSReadLineOption -MaximumHistoryCount 32767 -HistoryNoDuplicates -HistorySaveStyle SaveIncrementally
    # Commands starting with a space are not saved (like zsh HIST_IGNORE_SPACE)
    Set-PSReadLineOption -AddToHistoryHandler { param($line) -not $line.StartsWith(' ') }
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
    function ll { eza -alF @args }
    function la { eza -a @args }
} else {
    function ll { Get-ChildItem -Force @args }
    function la { Get-ChildItem -Force @args }
}

# Modern replacements, only when installed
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

# --- Key bindings ---
# Ctrl+G: jump to a ghq-managed repository with fzf
if ((Test-Command ghq) -and (Test-Command fzf) -and (Get-Module -ListAvailable PSReadLine)) {
    Set-PSReadLineKeyHandler -Chord 'Ctrl+g' -BriefDescription 'ghq + fzf' -ScriptBlock {
        $root = ghq root
        $repo = ghq list | fzf --reverse --height=50%
        [Microsoft.PowerShell.PSConsoleReadLine]::RevertLine()
        if ($repo) {
            $dir = Join-Path $root $repo
            [Microsoft.PowerShell.PSConsoleReadLine]::Insert("Set-Location '$dir'")
            [Microsoft.PowerShell.PSConsoleReadLine]::AcceptLine()
        }
    }
}

# --- Tools and prompt ---
if (Test-Command zoxide) { Invoke-Expression (& { (zoxide init powershell | Out-String) }) }
if (Test-Command mise) { Invoke-Expression (& { (mise activate pwsh | Out-String) }) }
if (Test-Command starship) { Invoke-Expression (& starship init powershell) }
