# Windows counterpart of install.sh: git config, Starship and the PowerShell profile.
# Usage (from any PowerShell):
#   powershell -ExecutionPolicy Bypass -File install.ps1 [-Delta]
# Keep this file ASCII: Windows PowerShell 5.1 misreads UTF-8 files that have no BOM.
param([switch]$Delta)

$ErrorActionPreference = 'Stop'
$BaseDir = $PSScriptRoot
$GitBaseDir = $BaseDir -replace '\\', '/'  # git config wants forward slashes

Write-Host "Installing lazd's dotfiles"

# git config
$includes = @(git config --global --get-all include.path)
if ($includes -notcontains "$GitBaseDir/gitconfig_base") {
    Write-Host "  Installing git config..."
    git config --global --add include.path "$GitBaseDir/gitconfig_base"
} else {
    Write-Host "  git config already installed"
}

# git user info
foreach ($key in 'user.name', 'user.email') {
    if (-not (git config --global --includes --get $key)) {
        Write-Host "  Setting git user information: $key..."
        git config --global $key (git config --file "$BaseDir\gitconfig_user" --get $key)
    }
}

# git ignore
if ((git config --global --includes --get core.excludesFile) -ne "$GitBaseDir/gitignore_global") {
    Write-Host "  Configuring .gitignore_global..."
    git config --global core.excludesFile "$GitBaseDir/gitignore_global"
}

# Starship prompt
if (-not (Get-Command starship -ErrorAction SilentlyContinue)) {
    Write-Host "  Installing Starship prompt..."
    winget install --id Starship.Starship --exact --source winget --accept-package-agreements --accept-source-agreements
} else {
    Write-Host "  Starship prompt already installed"
}

# delta
if ($Delta -and -not (Get-Command delta -ErrorAction SilentlyContinue)) {
    Write-Host "  Installing git-delta pager..."
    winget install --id dandavison.delta --exact --source winget --accept-package-agreements --accept-source-agreements
    $Delta = $true
}
if ($Delta -or (Get-Command delta -ErrorAction SilentlyContinue)) {
    git config --global core.pager delta
    git config --global interactive.diffFilter 'delta --color-only'
}

# Windows PowerShell refuses to run any profile until scripts are allowed
# (ignore the Process scope: it's Bypass when run as shown at the top)
$policy = Get-ExecutionPolicy -Scope CurrentUser
if ($policy -eq 'Undefined') { $policy = Get-ExecutionPolicy -Scope LocalMachine }
if ($policy -in 'Restricted', 'AllSigned', 'Undefined') {
    Write-Host "  Allowing local scripts (execution policy RemoteSigned for this user)..."
    try {
        Set-ExecutionPolicy -Scope CurrentUser RemoteSigned -Force
    } catch [System.Security.SecurityException] {
        # "overridden by a more specific scope" just means this run's Bypass; the setting was saved
    }
}

# Profiles of both Windows PowerShell 5.1 and PowerShell 7
$documents = [Environment]::GetFolderPath('MyDocuments')
$source = ". `"$BaseDir\profile.ps1`""
foreach ($folder in 'WindowsPowerShell', 'PowerShell') {
    $file = Join-Path $documents "$folder\Microsoft.PowerShell_profile.ps1"
    if ((Test-Path $file) -and (Select-String -Path $file -SimpleMatch -Quiet -Pattern $source)) {
        Write-Host "  profile.ps1 already installed in $file"
    } else {
        Write-Host "  Installing profile.ps1 in $file..."
        New-Item -ItemType Directory -Force (Split-Path $file) | Out-Null
        Add-Content -Path $file -Value "`r`n$source" -Encoding UTF8
    }
}

Write-Host "Open a new terminal to load the shell configuration!"
