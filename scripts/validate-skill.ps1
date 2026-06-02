[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Path
)

$ErrorActionPreference = "Stop"

$root = (Resolve-Path -LiteralPath $Path).Path
$errors = New-Object System.Collections.Generic.List[string]
$isGitRepo = Test-Path -LiteralPath (Join-Path $root ".git")
$isRepositoryLayout = Test-Path -LiteralPath (Join-Path $root "profiles")
$trackedFiles = @()
if ($isGitRepo) {
    $trackedFiles = & git -C $root ls-files
}

function Add-ValidationError([string]$Message) {
    $errors.Add($Message) | Out-Null
}

function Test-SkillFrontmatter([string]$SkillPath, [switch]$RequireUseWhenDescription) {
    if (-not (Test-Path -LiteralPath $SkillPath)) {
        Add-ValidationError "Missing SKILL.md: $SkillPath"
        return
    }

    $content = Get-Content -LiteralPath $SkillPath -Raw
    if (-not $content.StartsWith("---")) {
        Add-ValidationError "SKILL.md missing opening frontmatter marker: $SkillPath"
    }
    if ($content -notmatch "(?ms)^---\s*.*?^---") {
        Add-ValidationError "SKILL.md missing complete frontmatter block: $SkillPath"
    }
    if ($content -notmatch "(?m)^name:\s*[A-Za-z0-9-]+") {
        Add-ValidationError "SKILL.md missing valid name field: $SkillPath"
    }
    if ($content -notmatch "(?m)^description:\s*") {
        Add-ValidationError "SKILL.md missing description field: $SkillPath"
    }
    if ($RequireUseWhenDescription -and $content -notmatch "(?m)^description:\s*Use when ") {
        Add-ValidationError "SKILL.md description must start with 'Use when': $SkillPath"
    }
}

function Test-MarkdownLinks([string]$MarkdownPath) {
    $content = Get-Content -LiteralPath $MarkdownPath -Raw
    $content = [regex]::Replace($content, '(?ms)```.*?```', '')
    $base = Split-Path -Parent $MarkdownPath
    $linkMatches = [regex]::Matches($content, '\[[^\]]+\]\(([^)]+)\)')
    foreach ($match in $linkMatches) {
        $target = $match.Groups[1].Value
        if (
            $target.StartsWith("http://") -or
            $target.StartsWith("https://") -or
            $target.StartsWith("mailto:") -or
            $target.StartsWith("#")
        ) {
            continue
        }
        if ([System.IO.Path]::IsPathRooted($target)) {
            continue
        }
        $targetPath = $target.Split("#")[0]
        if ([string]::IsNullOrWhiteSpace($targetPath)) {
            continue
        }
        $resolved = Join-Path $base $targetPath
        if (-not (Test-Path -LiteralPath $resolved)) {
            Add-ValidationError "Broken markdown link in $MarkdownPath -> $target"
        }
    }
}

$requiredFiles = @("SKILL.md", "scripts\extract.py", "scripts\run-extract.ps1", "scripts\install-deps.ps1")
if ($isRepositoryLayout) {
    $requiredFiles += @(
        "profiles\codex\SKILL.md",
        "profiles\claude-amp\SKILL.md",
        "scripts\install-skill.ps1",
        "scripts\validate-skill.ps1",
        ".github\workflows\test.yml"
    )
}

foreach ($relative in $requiredFiles) {
    $fullPath = Join-Path $root $relative
    if (-not (Test-Path -LiteralPath $fullPath)) {
        Add-ValidationError "Missing required file: $relative"
    }
}

Test-SkillFrontmatter (Join-Path $root "SKILL.md") -RequireUseWhenDescription
if ($isRepositoryLayout) {
    Test-SkillFrontmatter (Join-Path $root "profiles\codex\SKILL.md") -RequireUseWhenDescription
    Test-SkillFrontmatter (Join-Path $root "profiles\claude-amp\SKILL.md")
}

$rootSkill = Join-Path $root "SKILL.md"
$codexSkill = Join-Path $root "profiles\codex\SKILL.md"
if ($isRepositoryLayout -and (Test-Path -LiteralPath $rootSkill) -and (Test-Path -LiteralPath $codexSkill)) {
    if ((Get-Content -LiteralPath $rootSkill -Raw) -ne (Get-Content -LiteralPath $codexSkill -Raw)) {
        Add-ValidationError "Root SKILL.md must match profiles/codex/SKILL.md"
    }
}

$forbiddenExtensions = @(".pdf", ".epub", ".mobi", ".azw", ".azw3", ".docx")

if ($isGitRepo) {
    $trackedFiles |
        Where-Object { $_ -match '(^|/)__pycache__/' } |
        ForEach-Object { Add-ValidationError "Forbidden tracked cache file: $_" }

    $trackedFiles |
        Where-Object { $forbiddenExtensions -contains ([System.IO.Path]::GetExtension($_).ToLowerInvariant()) } |
        ForEach-Object { Add-ValidationError "Forbidden tracked source document: $_" }
} else {
    Get-ChildItem -LiteralPath $root -Recurse -Directory -Force |
        Where-Object { $_.Name -eq "__pycache__" } |
        ForEach-Object { Add-ValidationError "Forbidden cache directory: $($_.FullName)" }

    Get-ChildItem -LiteralPath $root -Recurse -File -Force |
        Where-Object { $forbiddenExtensions -contains $_.Extension.ToLowerInvariant() } |
        ForEach-Object { Add-ValidationError "Forbidden source document: $($_.FullName)" }
}

Get-ChildItem -LiteralPath $root -Recurse -File -Include *.md |
    Where-Object { $_.FullName -notmatch "\\\.git\\" } |
    ForEach-Object { Test-MarkdownLinks $_.FullName }

if ($errors.Count -gt 0) {
    $errors | ForEach-Object { Write-Error $_ }
    exit 1
}

Write-Host "Validation passed for $root"
