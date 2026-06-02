[CmdletBinding()]
param(
    [ValidateSet("codex", "claude-amp")]
    [string]$Profile = "codex",

    [string]$Destination,

    [switch]$Backup
)

$ErrorActionPreference = "Stop"

$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$repoRoot = Split-Path -Parent $scriptRoot
$profileSkill = Join-Path $repoRoot "profiles\$Profile\SKILL.md"

if (-not (Test-Path -LiteralPath $profileSkill)) {
    throw "Profile SKILL.md not found: $profileSkill"
}

if (-not $Destination) {
    if ($Profile -eq "codex") {
        $Destination = Join-Path $env:USERPROFILE ".codex\skills\book-to-skill"
    } else {
        $Destination = Join-Path $env:USERPROFILE ".claude\skills\book-to-skill"
    }
}

if (Test-Path -LiteralPath $Destination) {
    if ($Backup) {
        $stamp = Get-Date -Format "yyyyMMdd-HHmmss"
        $parent = Split-Path -Parent $Destination
        $leaf = Split-Path -Leaf $Destination
        $backupPath = Join-Path $parent "$leaf.bak-$stamp"
        Move-Item -LiteralPath $Destination -Destination $backupPath
        Write-Host "Backed up existing skill to $backupPath"
    } else {
        throw "Destination already exists: $Destination. Use -Backup to preserve it first."
    }
}

New-Item -ItemType Directory -Force -Path $Destination | Out-Null
Copy-Item -LiteralPath $profileSkill -Destination (Join-Path $Destination "SKILL.md") -Force
Copy-Item -LiteralPath (Join-Path $repoRoot "README.md") -Destination $Destination -Force
Copy-Item -LiteralPath (Join-Path $repoRoot "LICENSE.md") -Destination $Destination -Force
Copy-Item -LiteralPath (Join-Path $repoRoot "scripts") -Destination $Destination -Recurse -Force

$cachePath = Join-Path $Destination "scripts\__pycache__"
if (Test-Path -LiteralPath $cachePath) {
    Remove-Item -LiteralPath $cachePath -Recurse -Force
}

Write-Host "Installed $Profile profile to $Destination"
