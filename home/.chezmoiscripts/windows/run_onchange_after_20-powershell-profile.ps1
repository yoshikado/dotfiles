# Make PowerShell 7 and Windows PowerShell 5.1 load the shared profile in
# ~/.config/powershell/profile.ps1 (managed by chezmoi).
#
# The profile files themselves live under Documents, which OneDrive often
# redirects, so chezmoi cannot manage them by path. Instead this script adds
# one loader line to each, and leaves anything else in them untouched.

$ErrorActionPreference = 'Stop'

$marker = '.config\powershell\profile.ps1'
$loader = @'

# Added by chezmoi (dotfiles): load the shared profile.
if (Test-Path "$HOME\.config\powershell\profile.ps1") { . "$HOME\.config\powershell\profile.ps1" }
'@

$documents = [Environment]::GetFolderPath('MyDocuments')
foreach ($folder in 'PowerShell', 'WindowsPowerShell') {
    $profilePath = Join-Path (Join-Path $documents $folder) 'profile.ps1'
    New-Item -ItemType Directory -Force -Path (Split-Path $profilePath) | Out-Null
    $hasLoader = (Test-Path $profilePath) -and
        (Select-String -Path $profilePath -SimpleMatch -Pattern $marker -Quiet)
    if (-not $hasLoader) {
        Add-Content -Path $profilePath -Value $loader
        Write-Host "Added the shared profile loader to $profilePath"
    }
}

# Profiles only load when the execution policy allows local scripts. That is a
# security setting (and may be set by your organization), so it is not changed
# here.
$policy = Get-ExecutionPolicy
if ($policy -in 'Restricted', 'AllSigned', 'Undefined') {
    Write-Warning ("The execution policy is '$policy', so PowerShell will not load profiles. " +
        "To allow it for your user, run: Set-ExecutionPolicy -Scope CurrentUser RemoteSigned")
}
