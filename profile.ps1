# PowerShell counterpart of rc: prompt, shared shortcuts and git helpers.
# install.ps1 dot-sources this from $PROFILE.
# Works in Windows PowerShell 5.1 and PowerShell 7. Keep this file ASCII:
# 5.1 misreads UTF-8 files that have no BOM.

$DotfilesDir = $PSScriptRoot

# git-* helper scripts, run as `git <name>` (git runs them with its own bash)
if (($env:PATH -split ';') -notcontains "$DotfilesDir\bin") {
    $env:PATH = "$DotfilesDir\bin;$env:PATH"
}

# emacs shortcuts, like `set -o emacs` in rc
Set-PSReadLineOption -EditMode Emacs

# prompt
$env:STARSHIP_CONFIG = "$DotfilesDir\starship.toml"
if ($env:SSH_CONNECTION) {
    $env:SESSION_ICON = [char]::ConvertFromUtf32(0x2601) + [char]0xFE0F + ' '  # cloud
} else {
    $env:SESSION_ICON = [char]::ConvertFromUtf32(0x1F4BB)  # laptop
}
if (Get-Command starship -ErrorAction SilentlyContinue) {
    Invoke-Expression (& starship init powershell)
}

# shortcuts shared with bash/zsh: see the aliases file for the format
foreach ($line in Get-Content "$DotfilesDir\aliases") {
    if ($line -match '^\s*(#|$)') { continue }
    $name, $command = $line.Trim() -split '\s+', 2
    # Built-in aliases (gc, gp, gl) win over functions, so drop them
    if (Get-Alias $name -ErrorAction SilentlyContinue) {
        Remove-Item -LiteralPath "alias:$name" -Force
    }
    Invoke-Expression "function global:$name { $command @args }"
}
Remove-Variable line, name, command

# Create a worktree for a new branch and cd into it
# Usage: worktree <branch-name>
function global:worktree {
    $dir = git wt-new @args
    if ($LASTEXITCODE -eq 0) { Set-Location $dir }
}
